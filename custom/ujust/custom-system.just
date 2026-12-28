# System recipes shipped in the image; user recipes can shadow these
# from ~/.config/debbie/just in a later phase.

# Show failed systemd units
check-services:
    systemctl --failed

# Show disk usage of bootc deployments and container storage
disk-usage:
    df -h / /var 2>/dev/null || df -h /
