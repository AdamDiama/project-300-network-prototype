# Project 300: Network Security (RADIUS, AAA, Logging)

> Authentication, device-access control and central logging layered on top of the segmented banking network. Prototyped in Cisco Packet Tracer; real Microsoft authentication demonstrated on the physical rack.

**Module:** Project 300

**Role documented here:** Network Security (RADIUS/AAA, NTP, syslog, security governance)

**Team:** Networking: *Adam* | Windows Administration: *Colin* | Database: *Thomas* | Network Security: *Tyler*

**Depends on:** the network build in [README.md](README.md) and Colin's Windows Server / Active Directory

**Status:** Config written; AAA/NTP/syslog pending integration with the RADIUS server (see [Status](#5-implementation-status))

---

## Table of Contents

1. [Overview](#1-overview)
2. [Identity and Authentication Design](#2-identity-and-authentication-design)
3. [Logging and Time](#3-logging-and-time)
4. [Configuration](#4-configuration)
5. [Implementation Status](#5-implementation-status)
6. [Testing Plan](#6-testing-plan)
7. [Security Controls Summary](#7-security-controls-summary)
8. [Limitations and Honest Scope](#8-limitations-and-honest-scope)
9. [Future Work](#9-future-work)

---

## 1. Overview

This component covers how people and devices are authenticated, and how the network records what happens. It sits on top of Adam's segmented network: the VLANs, ACLs and perimeter firewall provide separation; this layer adds **who is allowed in** and **a record of it**.

Three services run as virtual machines on the single physical server:

| Service | Owner | Role |
|---|---|---|
| Active Directory | Colin | Single source of identity |
| RADIUS (NPS) | Tyler | Authenticates device and network access against AD |
| Database | Thomas | Protected asset behind the controls |

Identity is centralised: the RADIUS server does not keep its own user list, it checks credentials against Active Directory. An account created or disabled in AD is honoured everywhere.

## 2. Identity and Authentication Design

**The authentication chain.** A login travels: user/device -> switch or router (the network access server) -> RADIUS server -> Active Directory -> permit or deny returns to the device.

**Two paths:**

- **RADIUS (via Windows NPS)** handles network and device-login access. Role is driven by AD security group membership.
- **Local fallback** on every device: if the RADIUS server is unreachable, a local admin account still works, so an outage never locks the team out. The console is kept local-only for the same reason; only the VTY (SSH) lines use RADIUS first.

**Addressing** (per the network [README](README.md#5-addressing-and-vlan-plan)):

| Item | Address | Notes |
|---|---|---|
| RADIUS server | 192.168.10.10 | Prototype stand-in; final VM at 192.168.10.30 |
| NAS source (RTR-CORE) | 2.2.2.2 (loopback0) | Matches the `SERVERS-IN` ACL permit |
| NAS source (SW-01) | 192.168.30.3 (VLAN 30) | Matches the `SERVERS-IN` permit to VLAN 30 |

**Packet Tracer vs real Microsoft auth.** Packet Tracer cannot run Windows Server, so inside PT the devices authenticate against PT's built-in AAA/RADIUS server. The real NPS-to-Active-Directory integration is demonstrated on the physical rack, where the Windows Server (AD + NPS) VM runs on the rack's server and the real network devices authenticate against it.

## 3. Logging and Time

- **Syslog.** All devices send logs to a central collector (prototype: 192.168.10.10). Keeping one collector means events across devices can be read on one timeline.
- **NTP.** All devices share one time source so log timestamps line up and hold up as evidence. Prototype master is RTR-EDGE; in production the Windows DC (AD) is the authoritative source.
- **Timestamps.** `service timestamps log datetime msec` on the IOS devices so each log line is timed.

## 4. Configuration

The device-side configuration is in [configs/SECURITY-AAA-NTP-SYSLOG.txt](configs/SECURITY-AAA-NTP-SYSLOG.txt). It contains an AAA/RADIUS, NTP and syslog block for each device (IOS syntax for SW-01, RTR-CORE and RTR-EDGE; ASA syntax for FW-01), plus coordination notes for the team.

**Order:** apply the IOS devices first, then FW-01. Keep the existing local admin account in place before enabling AAA.

## 5. Implementation Status

Honest state of each control, so nothing is claimed as done before it is.

| Control | Status |
|---|---|
| Network segmentation, ACLs, firewall, L2 hardening | Built (Adam) |
| RADIUS ACL path (`SERVERS-IN` permits 1812/1813) | Built (Adam) |
| AAA/RADIUS device login config | Written, pending server |
| NTP and syslog config | Written, pending server |
| RADIUS server (NPS) stood up and joined to AD | In progress |
| Real Microsoft (NPS + AD) auth on the physical rack | Planned |
| Penetration test of the controls | Planned |

## 6. Testing Plan

| # | Test | Expected |
|---|---|---|
| 1 | SSH login to a device with an AD account | Permitted via RADIUS |
| 2 | SSH login with RADIUS server offline | Local fallback account works |
| 3 | Wrong credentials | Rejected and logged |
| 4 | Device logs reach the syslog server | Entries visible on the collector |
| 5 | Timestamps consistent across devices | NTP synced, times match |
| 6 | Admin action recorded | Accounting entry present |

Each test is recorded with the command, expected vs actual result, and a screenshot.

## 7. Security Controls Summary

| Control | Where | Purpose |
|---|---|---|
| RADIUS authentication | All network devices | Central, AD-backed login |
| Local fallback + console-local | All devices | No lockout on RADIUS outage |
| Accounting | RTR-CORE, RTR-EDGE, SW-01 | Attribute admin actions |
| Central syslog | All devices -> collector | One reviewable log timeline |
| NTP | All devices | Correlatable, evidential timestamps |

## 8. Limitations and Honest Scope

- **Microsoft auth is not in Packet Tracer.** PT uses its own AAA server; the real NPS/AD stack is demonstrated on the physical rack.
- **Log collector sits in the servers VLAN.** In the prototype the syslog host is 192.168.10.10. A production build would place the collector in the management VLAN (30), isolated from user zones.
- **Services share VLAN 10.** RADIUS, AD and the database are on one flat servers VLAN on a single host. A production build would separate the cardholder-data zone and add a DMZ (see [Future Work](#9-future-work)).
- **Depends on the RADIUS server.** Device login, NTP and syslog cannot be fully demonstrated until the server VM is up.

## 9. Future Work

1. Stand up the RADIUS (NPS) VM and join it to Active Directory.
2. Move the log collector into the management VLAN and add a SIEM for alerting.
3. Separate the cardholder-data zone and add a DMZ VLAN.
4. 802.1X port-based authentication on access ports.
5. OSPF authentication and ACL logging on the physical rack.

---

*Project 300, Network Security component. Pairs with the Networking [README](README.md).*
