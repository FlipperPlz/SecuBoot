use std::env;
use std::fs;
use std::io::{self, Write};
use std::process::Command;

struct ConfigOption {
    name: &'static str,
    prompt: &'static str,
    default: &'static str,
}

const VERSION: &str = env!("CARGO_PKG_VERSION");
const CONFIG_OPTIONS: &[ConfigOption] = &[
    ConfigOption {
        name: "SB_HOSTNAME",
        prompt: "Hostname",
        default: "secuboot",
    },
    ConfigOption {
        name: "SB_TITLE",
        prompt: "ISO Title",
        default: "SecuBoot",
    },
    ConfigOption {
        name: "SB_SMARTCARD",
        prompt: "Smartcard Support",
        default: "yes"
    },
    ConfigOption {
        name: "SB_APKS",
        prompt: "Extra APKs",
        default: ""
    },
    ConfigOption {
        name: "SB_VERBOSE",
        prompt: "Verbose Boot",
        default: "no"
    },
    ConfigOption {
        name: "SB_RESCUE",
        prompt: "Rescue Shell",
        default: "yes"
    },
    ConfigOption {
        name: "SB_EXT4",
        prompt: "Allow ext4 images",
        default: "no"
    },
    ConfigOption {
        name: "SB_SEARCH",
        prompt: "Allow external images",
        default: "no"
    },
    ConfigOption {
        name: "SB_EMBEDDED",
        prompt: "Embedded encrypted boot image",
        default: "boot.img.gpg",
    },
    ConfigOption {
        name: "SB_ISO_NAME",
        prompt: "ISO Filename",
        default: "secuboot.iso",
    },
    ConfigOption {
        name: "SB_GPG_OPTS",
        prompt: "GPG Command Options",
        default: "",
    },
];

fn configure() -> io::Result<()> {
    let mut config_values = String::new();
    let stdin = io::stdin();
    let mut stdout = io::stdout();

    println!("\n=== Configuration ===\n");

    config_values.push_str(&format!("{}={}\n", "SB_VERSION", VERSION));

    for option in CONFIG_OPTIONS {
        print!("{} [{}]: ", option.prompt, option.default);
        stdout.flush()?;

        let mut input = String::new();
        stdin.read_line(&mut input)?;

        let value = input.trim();
        let value = if value.is_empty() {
            option.default
        } else {
            value
        };

        config_values.push_str(&format!("{}={}\n", option.name, value));
    }

    let config_path = "src/apkovl/config.sh";
    fs::write(config_path, config_values)?;

    println!("\nConfiguration saved to {}", config_path);
    Ok(())
}

fn build_docker() -> io::Result<()> {
    println!("\n=== Building Docker image ===\n");

    let docker_image = env::var("DOCKER_IMAGE").unwrap_or_else(|_| "apkovl".to_string());

    let status = Command::new("sudo")
        .args(&["docker", "buildx", "build", "--load", "-t", &docker_image, ".",])
        .status()?;

    if !status.success() {
        return Err(io::Error::new(
            io::ErrorKind::Other,
            "Docker build failed",
        ));
    }

    println!("\n=== Running Docker container to build ISO ===\n");

    let current_dir = env::current_dir()?;
    let mount_arg = format!("{}/output:/output", current_dir.display());

    let status = Command::new("sudo")
        .args(&["docker", "run", "-it", "--rm", "-v", &mount_arg, &docker_image])
        .status()?;

    if !status.success() {
        return Err(io::Error::new(
            io::ErrorKind::Other,
            "Docker run failed",
        ));
    }

    Ok(())
}

fn main() {
    println!("\n=== SecuBoot Tool ===\n");

    if let Err(e) = configure() {
        eprintln!("Configuration failed: {}", e);
        std::process::exit(1);
    }

    if let Err(e) = build_docker() {
        eprintln!("Docker build failed: {}", e);
        std::process::exit(1);
    }

    println!("\n=== ISO build complete ===");

    println!("\n=== Arch Linux Integration ===");
    println!("To use SecuBoot with an Arch Linux installation:");
    println!("1. Copy src/arch/initcpio/ to /usr/lib/initcpio/");
    println!("2. Add 'secuboot' to the HOOKS array in /etc/mkinitcpio.conf");
    println!("3. Install src/arch/systemd/secuboot-sync.service to /etc/systemd/system/");
    println!("4. Install src/arch/secuboot-sync.sh to /usr/bin/secuboot-sync");
    println!("5. Enable the sync service: systemctl enable secuboot-sync\n");
}
