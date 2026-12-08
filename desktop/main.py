
import sys
import time
import requests

from PySide6.QtWidgets import (
    QApplication, QWidget, QLabel, QPushButton,
    QVBoxLayout, QHBoxLayout, QLineEdit,
    QPlainTextEdit, QFrame
)

from PySide6.QtCore import Qt, QThread, Signal

from monitor import get_latest_records, EVENT_NAMES

BACKEND_URL = "http://127.0.0.1:8000"


# Background Windows Security Event Monitor

class EventMonitor(QThread):

    event_reported = Signal(str)
    monitor_error = Signal(str)
    heartbeat_status = Signal(str)

    def __init__(self, token, device_id):
        super().__init__()

        self.token = token
        self.device_id = device_id
        self.running = True

    def run(self):

        try:
            records = get_latest_records()

            last_record = max(
                (event.RecordNumber for event in records),
                default=0
            )

            self.event_reported.emit(
                "Windows event monitoring started."
            )

        except Exception as error:
            self.monitor_error.emit(str(error))
            return

        last_heartbeat = 0

        while self.running:

            # Send heartbeat every 10 seconds
            if time.monotonic() - last_heartbeat >= 10:

                try:
                    response = requests.post(
                        f"{BACKEND_URL}/devices/{self.device_id}/heartbeat",
                        headers={
                            "Authorization": f"Bearer {self.token}"
                        },
                        timeout=5
                    )

                    response.raise_for_status()

                    self.heartbeat_status.emit("Device: Online")

                except requests.RequestException as error:
                    self.heartbeat_status.emit(
                        f"Heartbeat failed: {error}"
                    )

                last_heartbeat = time.monotonic()

            try:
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

                    if not self.running:
                        break

                    event_id = event.EventID & 0xFFFF

                    if event_id not in EVENT_NAMES:
                        continue

                    event_type, severity = EVENT_NAMES[event_id]

                    description = (
                        f"Windows Event ID: {event_id}; "
                        f"Record: {event.RecordNumber}; "
                        f"Time: {event.TimeGenerated}"
                    )

                    response = requests.post(
                        f"{BACKEND_URL}/events/",
                        headers={
                            "Authorization": f"Bearer {self.token}"
                        },
                        json={
                            "device_id": self.device_id,
                            "event_type": event_type,
                            "severity": severity,
                            "description": description
                        },
                        timeout=5
                    )

                    response.raise_for_status()

                    self.event_reported.emit(
                        f"Detected and reported: {event_type}"
                    )

            except Exception as error:
                self.monitor_error.emit(str(error))

            self.msleep(2000)

    def stop(self):
        self.running = False


class SentinelApp(QWidget):

    def __init__(self):
        super().__init__()

        self.token = None
        self.device_id = None
        self.monitor_thread = None

        self.setWindowTitle("SENTINEL Security Dashboard")
        self.resize(750, 650)

        self.setStyleSheet("""
            QWidget {
                background-color: #101820;
                color: white;
                font-size: 14px;
            }

            QLabel#title {
                font-size: 30px;
                font-weight: bold;
                color: #00D4AA;
            }

            QLineEdit, QPlainTextEdit {
                background-color: #1C2935;
                border: 1px solid #34495E;
                padding: 10px;
                border-radius: 6px;
                color: white;
            }

            QPushButton {
                background-color: #00A88F;
                color: white;
                padding: 10px;
                border-radius: 6px;
                font-weight: bold;
            }

            QPushButton:hover {
                background-color: #008F79;
            }

            QFrame {
                background-color: #1C2935;
                border-radius: 10px;
            }
        """)

        main_layout = QVBoxLayout()

        title = QLabel("SENTINEL")
        title.setObjectName("title")
        title.setAlignment(Qt.AlignmentFlag.AlignCenter)

        subtitle = QLabel("PERSONAL SECURITY DASHBOARD")
        subtitle.setAlignment(Qt.AlignmentFlag.AlignCenter)

        main_layout.addWidget(title)
        main_layout.addWidget(subtitle)

        self.email = QLineEdit()
        self.email.setPlaceholderText("Email address")

        self.password = QLineEdit()
        self.password.setPlaceholderText("Password")
        self.password.setEchoMode(QLineEdit.EchoMode.Password)

        login_button = QPushButton("LOGIN")
        login_button.clicked.connect(self.login)

        main_layout.addWidget(self.email)
        main_layout.addWidget(self.password)
        main_layout.addWidget(login_button)

        device_card = QFrame()
        device_layout = QVBoxLayout(device_card)

        device_title = QLabel("DEVICE INFORMATION")

        self.device_info = QLabel("Not connected")
        self.backend_status = QLabel("Backend: Not connected")
        self.protection_status = QLabel("Monitoring: Not active")

        device_layout.addWidget(device_title)
        device_layout.addWidget(self.device_info)
        device_layout.addWidget(self.backend_status)
        device_layout.addWidget(self.protection_status)

        main_layout.addWidget(device_card)


        self.monitor_status = QLabel("Monitoring: Stopped")
        self.last_event = QLabel("Last detected event: None")

        main_layout.addWidget(self.monitor_status)
        main_layout.addWidget(self.last_event)

        monitor_layout = QHBoxLayout()

        self.start_button = QPushButton("START MONITORING")
        self.start_button.clicked.connect(self.start_monitor)

        self.stop_button = QPushButton("STOP MONITORING")
        self.stop_button.clicked.connect(self.stop_monitor)
        self.stop_button.setEnabled(False)

        monitor_layout.addWidget(self.start_button)
        monitor_layout.addWidget(self.stop_button)

        main_layout.addLayout(monitor_layout)


        button_layout = QHBoxLayout()

        report_button = QPushButton("SEND TEST EVENT")
        report_button.clicked.connect(self.send_event)

        refresh_button = QPushButton("REFRESH EVENTS")
        refresh_button.clicked.connect(self.get_events)

        button_layout.addWidget(report_button)
        button_layout.addWidget(refresh_button)

        main_layout.addLayout(button_layout)

        self.events_display = QPlainTextEdit()
        self.events_display.setReadOnly(True)
        self.events_display.setPlaceholderText(
            "Recent security events will appear here..."
        )

        main_layout.addWidget(self.events_display)

        self.setLayout(main_layout)

    def login(self):

        try:
            response = requests.post(
                f"{BACKEND_URL}/auth/login",
                json={
                    "email": self.email.text(),
                    "password": self.password.text()
                },
                timeout=5
            )

            if response.status_code == 200:

                self.token = response.json()["access_token"]
                self.password.clear()

                self.backend_status.setText(
                    "Backend: Connected"
                )

                self.get_devices()
                self.get_events()

                self.monitor_status.setText("Monitoring: Stopped")
                self.start_button.setEnabled(True)
                self.stop_button.setEnabled(False)

            else:
                self.backend_status.setText(
                    f"Login failed: {response.status_code}"
                )

        except requests.RequestException:
            self.backend_status.setText(
                "Backend: Connection failed"
            )

    def get_devices(self):

        try:
            response = requests.get(
                f"{BACKEND_URL}/devices/",
                headers={
                    "Authorization": f"Bearer {self.token}"
                },
                timeout=5
            )

            response.raise_for_status()

            devices = response.json()

            for device in devices:

                if device["platform"] == "Windows":

                    self.device_id = device["id"]

                    self.device_info.setText(
                        f"Device: {device['device_name']}\n"
                        f"Database ID: {device['id']}\n"
                        f"Platform: {device['platform']}"
                    )

                    return

            self.device_id = None

            self.device_info.setText(
                "No Windows device registered."
            )

        except requests.RequestException:
            self.device_info.setText(
                "Unable to retrieve device information."
            )

    
    def start_monitor(self):

        if not self.token or not self.device_id:
            self.backend_status.setText("Please log in first.")
            return

        if self.monitor_thread and self.monitor_thread.isRunning():
            return

        self.monitor_thread = EventMonitor(
            self.token,
            self.device_id
        )

        self.monitor_thread.event_reported.connect(
            self.on_event_reported
        )

        self.monitor_thread.monitor_error.connect(
            self.on_monitor_error
        )

        self.monitor_thread.heartbeat_status.connect(
            self.on_heartbeat_status
        )

        self.monitor_thread.finished.connect(
            self.on_monitor_stopped
        )

        self.monitor_thread.start()

        self.start_button.setEnabled(False)
        self.stop_button.setEnabled(True)

        self.monitor_status.setText("Monitoring: Starting...")

    def on_monitor_stopped(self):

        self.monitor_status.setText("Monitoring: Stopped")

        self.start_button.setEnabled(True)
        self.stop_button.setEnabled(False)


    def on_event_reported(self, message):

        self.monitor_status.setText("Monitoring: Active")

        self.backend_status.setText(message)

        self.last_event.setText(
            "Last detected event: " + message
        )

        self.get_events()

    def on_monitor_error(self, error):

        self.protection_status.setText(
            "Monitoring: Error or unavailable"
        )

        self.backend_status.setText(
            f"Monitor error: {error}"
        )

    def send_event(self):

        if not self.token or not self.device_id:
            self.backend_status.setText(
                "Please log in first."
            )
            return

        try:
            response = requests.post(
                f"{BACKEND_URL}/events/",
                headers={
                    "Authorization": f"Bearer {self.token}"
                },
                json={
                    "device_id": self.device_id,
                    "event_type": "manual_test",
                    "severity": "low",
                    "description": "Test event from SENTINEL dashboard."
                },
                timeout=5
            )

            response.raise_for_status()

            self.backend_status.setText(
                "Test event saved successfully."
            )

            self.get_events()

        except requests.RequestException:
            self.backend_status.setText(
                "Unable to send test event."
            )

    def get_events(self):

        if not self.token:
            return

        try:
            response = requests.get(
                f"{BACKEND_URL}/events/",
                headers={
                    "Authorization": f"Bearer {self.token}"
                },
                timeout=5
            )

            response.raise_for_status()

            events = response.json()

            if not events:
                self.events_display.setPlainText(
                    "No security events found."
                )
                return

            output = ""

            for event in events:

                output += (
                    f"Event: {event['event_type']}\n"
                    f"Severity: {event['severity']}\n"
                    f"Description: {event['description']}\n"
                    f"Date: {event['created_at']}\n"
                    "--------------------------------\n"
                )

            self.events_display.setPlainText(output)

        except requests.RequestException:
            self.events_display.setPlainText(
                "Backend connection failed."
            )

    def closeEvent(self, event):

        if self.monitor_thread and self.monitor_thread.isRunning():

            self.monitor_thread.stop()
            self.monitor_thread.wait(3000)

        event.accept()

    
    def stop_monitor(self):

        if self.monitor_thread and self.monitor_thread.isRunning():

            self.monitor_thread.stop()

            self.monitor_status.setText("Monitoring: Stopping...")

            self.stop_button.setEnabled(False)

    def on_heartbeat_status(self, message):

        self.protection_status.setText(
            f"Monitoring: Active | {message}"
        )



app = QApplication(sys.argv)

window = SentinelApp()
window.show()

sys.exit(app.exec())
