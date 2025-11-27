import argparse
import sys

import paramiko


def main() -> int:
    parser = argparse.ArgumentParser(description="Run commands on the legacy VDS.")
    parser.add_argument(
        "--cmd",
        action="append",
        dest="commands",
        required=True,
        help="Command to run on the remote host. Can be set multiple times.",
    )
    parser.add_argument(
        "--host",
        default="62.109.16.20",
        help="Remote host address (default: 62.109.16.20).",
    )
    parser.add_argument("--user", default="root", help="SSH username (default: root).")
    parser.add_argument(
        "--password",
        default="RqC4ewnv",
        help="SSH password (default: provided legacy password).",
    )
    args = parser.parse_args()

    client = paramiko.SSHClient()
    client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    client.connect(args.host, username=args.user, password=args.password)

    try:
        for command in args.commands:
            sys.stdout.write(f"$ {command}\n")
            sys.stdout.flush()
            stdin, stdout, stderr = client.exec_command(command)
            sys.stdout.buffer.write(stdout.read())
            sys.stderr.buffer.write(stderr.read())
            exit_code = stdout.channel.recv_exit_status()
            if exit_code != 0:
                return exit_code
    finally:
        client.close()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

