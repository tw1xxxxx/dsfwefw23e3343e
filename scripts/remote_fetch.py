import argparse
from pathlib import Path

import paramiko


def main() -> int:
    parser = argparse.ArgumentParser(description="Download a file from the legacy VDS.")
    parser.add_argument("remote_path", help="Path to the remote file.")
    parser.add_argument("local_path", help="Where to store the downloaded file.")
    parser.add_argument("--host", default="62.109.16.20")
    parser.add_argument("--user", default="root")
    parser.add_argument("--password", default="RqC4ewnv")
    args = parser.parse_args()

    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(args.host, username=args.user, password=args.password)

    try:
        sftp = client.open_sftp()
        local_path = Path(args.local_path)
        local_path.parent.mkdir(parents=True, exist_ok=True)
        sftp.get(args.remote_path, str(local_path))
    finally:
        client.close()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

