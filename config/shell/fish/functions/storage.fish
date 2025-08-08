function storage
    switch $argv[1]
        case list ls
            echo "Mounted storage devices:"
            df -h | grep -E "/mnt|/media"
        case usage space
            echo "Storage usage summary:"
            df -h --total | tail -n 1
            echo ""
            echo "Per-device usage:"
            df -h | grep -E "/mnt|/media" | while read -r line
                echo "  $line"
            end
        case mounts
            echo "All mount points:"
            mount | grep -E "/mnt|/media"
        case fstab
            echo "Storage entries in fstab:"
            grep -E "/mnt|/media" /etc/fstab
        case health check
            echo "Storage health check:"
            for mount in /mnt/*
                if mountpoint -q "$mount"
                    echo "✅ $mount is mounted"
                else
                    echo "❌ $mount is not mounted"
                end
            end
        case remount
            echo "Remounting all storage devices..."
            sudo mount -a
        case '*'
            echo "Storage management commands:"
            echo "  storage list      - Show mounted storage"
            echo "  storage usage     - Show storage usage"
            echo "  storage mounts    - Show all mounts"
            echo "  storage fstab     - Show fstab entries"
            echo "  storage health    - Check mount status"
            echo "  storage remount   - Remount all devices"
    end
end
