
import time
import requests
import getpass
import ctypes
import platform

API = "http://127.0.0.1:8000"
POLL_INTERVAL = 5


def login():
    email = input("Email: ")
    password = getpass.getpass("Password: ")

    response = requests.post(
        API + "/auth/login",
        json={"email": email, "password": password},
        timeout=5
    )

    response.raise_for_status()
    return response.json()["access_token"]


def get_windows_device(token):
    response = requests.get(
        API + "/devices/",
        headers={"Authorization": f"Bearer {token}"},
        timeout=5
    )

    response.raise_for_status()

    for device in response.json():
        if device["platform"] == "Windows":
            return device["id"]

    raise Exception("Windows device not found.")


def execute_command(command_type):
    if command_type == "lock":

        if platform.system() != "Windows":
            return False

        result = ctypes.windll.user32.LockWorkStation()
        return bool(result)

    print("Unsupported command:", command_type)
    return False


def acknowledge(token, command_id, status):
    response = requests.post(
        f"{API}/commands/{command_id}/acknowledge",
        headers={"Authorization": f"Bearer {token}"},
        json={"status": status},
        timeout=5
    )

    response.raise_for_status()


def listen(token, device_id):
    headers = {"Authorization": f"Bearer {token}"}

    print("\nSENTINEL Command Listener Started")
    print("Windows Device ID:", device_id)
    print("Waiting for commands...")
    print("Press Ctrl+C to stop.\n")

    while True:
        try:
            response = requests.post(
                f"{API}/commands/device/{device_id}/claim",
                headers=headers,
                timeout=5
            )

            response.raise_for_status()
            command = response.json()

            if command is not None:
                command_id = command["id"]
                command_type = command["command_type"]

                print("\nCommand received:", command_type)
                print("Command ID:", command_id)

                try:
                    success = execute_command(command_type)

                    status = "completed" if success else "failed"

                    acknowledge(token, command_id, status)

                    print("Command result:", status)

                except Exception as error:
                    print("Execution error:", error)

                    try:
                        acknowledge(token, command_id, "failed")
                    except requests.RequestException as ack_error:
                        print("Acknowledgement error:", ack_error)

        except requests.RequestException as error:
            print("Backend connection error:", error)

        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    try:
        token = login()
        device_id = get_windows_device(token)
        listen(token, device_id)

    except KeyboardInterrupt:
        print("\nSENTINEL Listener Stopped.")

    except Exception as error:
        print("\nError:", error)
