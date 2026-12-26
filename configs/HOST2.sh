# HOST2 - Alpine Linux, LACP bond to LEAF2 and LEAF3
sudo modprobe bonding mode=802.3ad miimon=100 lacp_rate=1
sudo ip addr flush dev eth0
sudo ethtool -s eth0 speed 1000 duplex full
sudo ethtool -s eth1 speed 1000 duplex full
sudo ip link set eth0 down
sudo ip link set eth1 down
sudo ip link set bond0 up
sudo sh -c 'echo +eth0 > /sys/class/net/bond0/bonding/slaves'
sudo sh -c 'echo +eth1 > /sys/class/net/bond0/bonding/slaves'
sudo ip addr add 192.168.10.20/24 dev bond0
sudo ip route add default via 192.168.10.1
