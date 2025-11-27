import argparse
from pathlib import Path

import paramiko


def main() -> int:
    parser = argparse.ArgumentParser(description="Upload a file to the legacy VDS.")
    parser.add_argument("local_path", help="Path to the local file.")
    parser.add_argument("remote_path", help="Destination path on the remote host.")
    parser.add_argument("--host", default="62.109.16.20")
    parser.add_argument("--user", default="root")
    parser.add_argument("--password", default="RqC4ewnv")
    args = parser.parse_args()

    local_path = Path(args.local_path)
    if not local_path.exists():
        raise FileNotFoundError(f"Local file not found: {local_path}")

    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(args.host, username=args.user, password=args.password)

    try:
        sftp = client.open_sftp()
        remote_dir = Path(args.remote_path).parent
        try:
            sftp.stat(str(remote_dir))
        except FileNotFoundError:
            # Recursively create directories
            current = Path("/")
            for part in remote_dir.parts:
                current = current / part
                try:
                    sftp.stat(str(current))
                except FileNotFoundError:
                    sftp.mkdir(str(current))
        sftp.put(str(local_path), args.remote_path)
    finally:
        client.close()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

