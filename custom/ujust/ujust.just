# Debbie system recipes. Run via `ujust <recipe>`.
import 'custom-system.just'

# List available recipes
default:
    @ujust --list

# Stage the latest bootc image update (applies on next reboot)
update:
    sudo bootc upgrade

# Show bootc deployment status
status:
    bootc status

# Roll back to the previous deployment
rollback:
    sudo bootc rollback
