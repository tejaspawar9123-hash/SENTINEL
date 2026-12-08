
import time
import getpass
import requests
import win32evtlog

API = "http://127.0.0.1:8000"
POLL_INTERVAL = 2

EVENT_NAMES = {
    4625: ("failed_login", "medium"),
    4800: ("windows_locked", "low"),
    4801: ("windows_unlocked", "low")
}



def login():
    email = input("Email: ")
    password = getpass.getpass("Password: ")

    response = requests.post(
        API + "/auth/login",
        json={
            "email": email,
            "password": password
        }
    )

    if response.status_code != 200:
        print("Login response:", response.text)

    response.raise_for_status()
    return response.json()["access_token"]



def get_device_id(token):
    response = requests.get(
        API + "/devices/",
        headers={"Authorization": f"Bearer {token}"}
    )

    response.raise_for_status()

    devices = response.json()

    for device in devices:
        if device["platform"] == "Windows":
            return device["id"]

    raise Exception("Windows device not registered.")


def send_event(token, device_id, event_type, severity, description):
    response = requests.post(
        API + "/events/",
        headers={"Authorization": f"Bearer {token}"},
        json={
            "device_id": device_id,
            "event_type": event_type,
            "severity": severity,
            "description": description
        }
    )

    response.raise_for_status()


def get_latest_records():
    log = win32evtlog.OpenEventLog("localhost", "Security")

    try:
        records = win32evtlog.ReadEventLog(
            log,
            win32evtlog.EVENTLOG_BACKWARDS_READ |
            win32evtlog.EVENTLOG_SEQUENTIAL_READ,
            0
        )

        return records or []

    finally:
        win32evtlog.CloseEventLog(log)


def monitor(token, device_id):
    records = get_latest_records()

    last_record = max(
        (event.RecordNumber for event in records),
        default=0
    )

    print("\nSENTINEL Monitor Started")
    print("Windows Device ID:", device_id)
    print("Last existing record:", last_record)
    print("Monitoring new security events...")
    print("Press Ctrl+C to stop.\n")

    while True:
        records = get_latest_records()

        new_records = sorted(
            [
                event for event in records
                if event.RecordNumber > last_record
            ],
            key=lambda event: event.RecordNumber
        )

        for event in new_records:
            last_record = event.RecordNumber

            event_id = event.EventID & 0xFFFF

            if event_id not in EVENT_NAMES:
                continue

            event_type, severity = EVENT_NAMES[event_id]

            description = (
                f"Windows Event ID: {event_id}; "
                f"Record: {event.RecordNumber}; "
                f"Time: {event.TimeGenerated}"
            )

            print("Detected:", event_type)

            try:
                send_event(
                    token,
                    device_id,
                    event_type,
                    severity,
                    description
                )

                print("Reported successfully:", event_type)

            except requests.RequestException as error:
                print("Backend reporting failed:", error)

        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    try:
        token = login()
        device_id = get_device_id(token)
        monitor(token, device_id)

    except KeyboardInterrupt:
        print("\nSENTINEL Monitor Stopped.")

    except Exception as error:
        print("\nError:", error)
