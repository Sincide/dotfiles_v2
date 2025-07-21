function cisco-ssh --description "SSH to Cisco devices with legacy key exchange support"
    if test (count $argv) -eq 0
        echo "Usage: cisco-ssh [user@]hostname [ssh-options]"
        echo "Example: cisco-ssh admin@10.0.0.10"
        echo "Example: cisco-ssh admin@switch1 -p 2222"
        return 1
    end

    set -l host $argv[1]
    set -l ssh_opts $argv[2..-1]
    
    ssh -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group-exchange-sha1 \
        -o HostKeyAlgorithms=+ssh-rsa \
        -o PubkeyAcceptedKeyTypes=+ssh-rsa \
        $ssh_opts $host
end