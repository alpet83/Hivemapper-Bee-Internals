#!/bin/sh

sleep 5
ifup -a

/data/sbin/iptables-legacy-restore < /etc/iptables.d/rules.v4
date > /var/log/started.log
