# Licensing

**Decision (2026-12-09): the whole repository is AGPL-3.0-or-later**
(SPDX `AGPL-3.0-or-later`, full text in `LICENSE`).

## Why the AGPL

- Like the GPL, anyone who distributes FIDI or ARANGXU, modified or not, must
  pass on the source under the same licence.
- Section 13 adds the network case: if someone runs a modified version as a
  service (for example an MCP server or a web tool on a server), users of that
  service must be offered its source. FIDI is used through MCP and services on
  qimono.online, so this is the case that matters.
- The LGPL goes the other way (it lets proprietary programs link the code) and
  there is no "Lesser AGPL".

## Why "or later"

Section 14 of the AGPL lets recipients follow version 3 **or any later
version** published by the Free Software Foundation. Consequences:

- If an AGPL version 4 appears, FIDI code can still be combined with v4 code.
- Guix itself is GPL-3.0-or-later; combining GPL-3.0 and AGPL-3.0 code is
  explicitly allowed by section 13 of both licences.
- The trust is placed in the FSF's promise that later versions stay "similar
  in spirit".

## The proxy option (not used, documented)

Section 14 also lets a project name a **proxy** who decides publicly whether a
future version is accepted. A project using it writes "version 3 of the
License, or any later version accepted by [proxy]" and the proxy's public
statement of acceptance then permanently authorizes that version. It sits
between "only" (frozen at v3) and "or later" (automatic). FIDI uses plain "or
later" today; Qimono (TM) can still switch to a proxy for future releases,
because Albert Gruning is the sole copyright holder.

## Contributions

Contributions are accepted under AGPL-3.0-or-later. If other copyright holders
join, any later relicensing needs their agreement, which is when the choice
above stops being reversible.

This is a description of how the licence texts work, not legal advice.
