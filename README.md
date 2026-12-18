<img src="images/main.png" alt="TrevVM logo" width="120">


# $\color{#0B1F4B}{\textsf{Trev}}\color{#66C7F2}{\textsf{VM}}$ 🖥 (run this in a deployed environment)

Here at TrevVM we try to make everything simple and easy. This Easy-to-use Linux desktop is great to use for <b>heavily-restricted</b> access to certain things that appear blocked or unavailable. We use pull requests to make sure our code is safe, then commit the changes on branches, and it's very up-to-date. 

We'll hunt down any issues or bugs to keep this service functioning properly.

<b>We also use this to test features that can be added sooner in codespaces.</b>

## Current Announcements 🤯
##### We'll keep a post with more info in our discussions tab.

### Updated as of: 11-24-2026
-----
##### Current Title: <a href="https://github.com/AuthTrevor/TrevVM/discussions/85">TrevVM - Windows Supported</a>
#### This Thanksgiving, TrevVM has made a new repo in which now you can use windows desktops in codespaces via a Docker container. Now you can have a windows 11 (or something else) in your computer today! We will continue to make any changes if needed. Click <a href="https://github.com/AuthTrevor/TrevVM-2">here</a> to get your new TrevVM, now faster, quicker, and hands-free installation. No more Command line anymore!


## Installation 🔑

> NOTE: You must have a GitHub account to install this properly and work this.
### Make a codespaces by pressing the green code button. 
-----
<img width="212" height="44" alt="image" src="https://github.com/user-attachments/assets/203e9997-0719-4c63-855f-57f05b68ca3b" />


### Then click Create codespaces on main. 
-----
<img width="398" height="261" alt="image-create" src="https://github.com/user-attachments/assets/98e13e24-a5d8-4349-a98b-1eba2a5089cc" />

### Go to your terminal and then type in the command below:

> NOTE: When installing on the codespaces terminal, <b>DO NOT</b> mess with any files or exit the codespaces, or else this will not work.
-----

### Terminal CMD: ✨


```
curl -O https://raw.githubusercontent.com/AuthTrevor/TrevVM/main/install.sh
chmod +x install.sh
./install.sh
```


## Portable Windows build (experimental)

This option runs a lightweight Ubuntu 24.04 XFCE desktop in QEMU and does not require Docker or Codespaces on the Windows computer. It is a separate lightweight build, so it does not include every optional TrevVM app or customization. The VM disk is sparse and capped at 16 GiB; its actual storage use grows as the guest writes data. The download is several gigabytes, and software emulation is slower and is not suitable for gaming or 3D workloads.

1. Open **Actions** and run **Build Portable TrevVM for Windows**. Wait for both jobs to finish.
2. Download the `TrevVM-Windows-Portable` artifact and extract it to a writable folder.
3. Run `Start-TrevVM.cmd`. Open `http://localhost:3000` in a browser, or use VS Code's **Simple Browser**.
4. To shut down cleanly, run `Stop-TrevVM.cmd`. Keep the extracted folder; `trevvm.qcow2` stores the VM's changes.

The package includes QEMU, so no separate installation or administrator access is intended. It requires a 64-bit x86 Windows computer with about 4 GiB of free RAM. TrevVM is accessible only from the same computer. The VM has a 16 GiB maximum virtual disk; host storage can approach that amount plus small VM/QEMU overhead. Windows or organization security policies may still block running downloaded software. If blocked, use an approved installation method rather than bypassing those policies.

## Alternative Installation ⚙️

#### Click <a href="https://github.com/codespaces/">this</a> and click the blank template, then run the cmd above. 


#### (Do this to have best performance and lower disk space. Ideal for gaming or high performance work.)
## Q&A 📢
> - What are some limitations?

The process for installing can be very long - (as long as 30 minutes max) and the desktop can overload the CPU if you're on the free tier.

> - Why is this better than a proxy browser?

Well, why would you want to get interrupted by school blockers? We insure that our reputation is clean, and safe. We never have been detected.

#### In summary, we have all these questions a lot. But we make sure this is super perfect. TrevVM is dominant over your school blockers. Trust us.
## Cool Add-ons 📜

- Enjoy a panic button at your disposal (press equal key to redirect)
- No ads or trackers.
- Real games, the ability to install anything. (ex. any exe that can be ran on windows - select the wine app on the installer)
- A verified reputation of not being blocked by School or Work website blockers.

## Wiki 🗳️

#### I'm sure some of y'all can get confused from all the stuff that works here, we will try to explain and have easy access on our page wiki to make things easier. It can make things get clearer for any questions.

> ### NOTE: These files are subject to changes, so if you still have any questions, go to discussions.
-----
<i>Quick links that are "useful"</i>
- <a href="https://github.com/AuthTrevor/TrevVM/wiki">Wiki</a>
- <a href="https://github.com/AuthTrevor/TrevVM/fork">Fork - You need it to have a save state if you wanna make your own changes.</a>
- <a href="https://github.com/AuthTrevor/TrevVM/discussions">Discussions</a>
###### (C) 2026-present <a href="https://github.com/AuthTrevor/TrevVM/">TrevVM</a> and its contributors. Always follow the rules and policies of the repo before making/create anything to/from the repo.



