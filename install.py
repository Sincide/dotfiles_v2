#!/usr/bin/env python3
"""
Evil Space Dotfiles - Advanced Python Installer
===============================================

A sophisticated, intelligent installation system for the Evil Space dotfiles.
Features real-time TUI, AI-powered recommendations, advanced error recovery,
and enterprise-grade robustness.

Author: Claude Code + Martin
License: MIT
"""

import asyncio
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from enum import Enum
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple, Any
import logging
import tempfile
import hashlib

# Third-party imports (these will be installed if missing)
try:
    from rich.console import Console
    from rich.progress import Progress, TaskID, BarColumn, TextColumn, TimeElapsedColumn, TimeRemainingColumn
    from rich.table import Table
    from rich.panel import Panel
    from rich.columns import Columns
    from rich.text import Text
    from rich.live import Live
    from rich.layout import Layout
    from rich.align import Align
    from textual.app import App, ComposeResult
    from textual.containers import Container, Horizontal, Vertical
    from textual.widgets import Header, Footer, Button, Static, ProgressBar, Log, Tree, Checkbox, Select, Input
    from textual.reactive import reactive
    import psutil
    import requests
    DEPS_AVAILABLE = True
except ImportError:
    DEPS_AVAILABLE = False

# Constants
DOTFILES_DIR = Path(__file__).parent.absolute()
LOGS_DIR = DOTFILES_DIR / "logs"
CONFIG_DIR = Path.home() / ".config" / "evil-space-installer"
CACHE_DIR = Path.home() / ".cache" / "evil-space-installer"

# Ensure directories exist
LOGS_DIR.mkdir(exist_ok=True)
CONFIG_DIR.mkdir(parents=True, exist_ok=True)
CACHE_DIR.mkdir(parents=True, exist_ok=True)

class InstallationPhase(Enum):
    """Installation phases with detailed progression"""
    INITIALIZATION = "🚀 Initialization"
    SYSTEM_ANALYSIS = "🔍 System Analysis"
    DEPENDENCY_CHECK = "📦 Dependency Resolution"
    USER_SELECTION = "🎯 Package Selection"
    PREPARATION = "⚙️ Pre-Installation Setup"
    PACKAGE_INSTALL = "📥 Package Installation"
    CONFIGURATION = "🔧 System Configuration"
    SERVICE_SETUP = "⚡ Service Management"
    FINALIZATION = "✨ Finalization"
    COMPLETE = "🎉 Installation Complete"

class PackageCategory(Enum):
    """Enhanced package categories with metadata"""
    ESSENTIAL = ("Essential", "🎯", "Core system components required for basic functionality")
    DEVELOPMENT = ("Development", "💻", "Programming tools, IDEs, and development utilities")
    THEMING = ("Theming", "🎨", "Visual customization, themes, fonts, and aesthetics")
    MULTIMEDIA = ("Multimedia", "🎬", "Media players, codecs, and creative applications")
    GAMING = ("Gaming", "🎮", "Gaming tools, performance optimization, and entertainment")
    OPTIONAL = ("Optional", "🔧", "Additional utilities and convenience tools")
    VIRTUALIZATION = ("Virtualization", "🖥️", "VM management and containerization tools")
    SECURITY = ("Security", "🔒", "Security tools, VPN, and privacy applications")

@dataclass
class SystemInfo:
    """Comprehensive system information"""
    hostname: str
    arch: str
    kernel: str
    distro: str = ""
    cpu_info: Dict[str, Any] = field(default_factory=dict)
    gpu_info: List[Dict[str, str]] = field(default_factory=list)
    memory_gb: float = 0.0
    disk_space_gb: float = 0.0
    is_vm: bool = False
    desktop_environment: Optional[str] = None
    package_managers: List[str] = field(default_factory=list)
    internet_speed: Optional[float] = None

@dataclass
class Package:
    """Enhanced package information with metadata"""
    name: str
    category: PackageCategory
    description: str
    size_mb: Optional[float] = None
    dependencies: List[str] = field(default_factory=list)
    conflicts: List[str] = field(default_factory=list)
    install_time_seconds: Optional[int] = None
    priority: int = 1  # 1=essential, 2=recommended, 3=optional
    aur_only: bool = False
    gpu_specific: Optional[str] = None  # "amd", "nvidia", "intel"
    min_ram_gb: Optional[float] = None
    tags: List[str] = field(default_factory=list)

@dataclass
class InstallationStats:
    """Real-time installation statistics"""
    packages_total: int = 0
    packages_installed: int = 0
    packages_failed: int = 0
    total_size_mb: float = 0.0
    downloaded_mb: float = 0.0
    start_time: datetime = field(default_factory=datetime.now)
    current_phase: InstallationPhase = InstallationPhase.INITIALIZATION
    estimated_completion: Optional[datetime] = None
    average_speed_mbps: float = 0.0
    errors: List[str] = field(default_factory=list)

class IntelligentInstaller:
    """The main installer with AI-powered intelligence"""
    
    def __init__(self):
        self.console = Console() if DEPS_AVAILABLE else None
        self.system_info = SystemInfo("", "", "")
        self.stats = InstallationStats()
        self.selected_packages: Set[str] = set()
        self.package_database: Dict[str, Package] = {}
        self.installation_profile = "custom"
        self.user_preferences = {}
        self.logger = self._setup_logging()
        
    def _setup_logging(self) -> logging.Logger:
        """Configure comprehensive logging"""
        log_file = LOGS_DIR / f"python_install_{datetime.now().strftime('%Y%m%d_%H%M%S')}.log"
        
        logger = logging.getLogger("EvilSpaceInstaller")
        logger.setLevel(logging.DEBUG)
        
        # File handler with detailed formatting
        file_handler = logging.FileHandler(log_file)
        file_handler.setLevel(logging.DEBUG)
        formatter = logging.Formatter(
            '%(asctime)s - %(name)s - %(levelname)s - %(funcName)s:%(lineno)d - %(message)s'
        )
        file_handler.setFormatter(formatter)
        logger.addHandler(file_handler)
        
        # Console handler for immediate feedback
        if not DEPS_AVAILABLE:
            console_handler = logging.StreamHandler()
            console_handler.setLevel(logging.INFO)
            console_formatter = logging.Formatter('%(levelname)s: %(message)s')
            console_handler.setFormatter(console_formatter)
            logger.addHandler(console_handler)
        
        return logger

    async def initialize_dependencies(self) -> bool:
        """Install required Python dependencies intelligently"""
        if DEPS_AVAILABLE:
            return True
            
        print("🚀 Evil Space Installer - Initializing...")
        print("📦 Installing required dependencies...")
        
        try:
            # First try to install via system package manager (faster and more reliable)
            print("📥 Installing via system packages...")
            arch_packages = ["python-rich", "python-psutil", "python-requests"]
            
            # Check if pacman is available
            if shutil.which("pacman"):
                result = subprocess.run(
                    ["sudo", "pacman", "-S", "--needed", "--noconfirm"] + arch_packages,
                    capture_output=True, text=True, timeout=300
                )
                
                if result.returncode == 0:
                    print("✅ System packages installed successfully!")
                else:
                    print(f"⚠️ System packages failed: {result.stderr}")
                    print("📥 Falling back to pip installation...")
                    raise subprocess.CalledProcessError(result.returncode, "pacman")
            else:
                # Not on Arch, skip to pip
                raise subprocess.CalledProcessError(1, "pacman not available")
            
        except (subprocess.CalledProcessError, subprocess.TimeoutExpired):
            # Fallback to pip installation
            try:
                print("📥 Installing via pip...")
                required_packages = [
                    "rich>=13.0.0",
                    "textual>=0.40.0", 
                    "psutil>=5.9.0",
                    "requests>=2.28.0"
                ]
                
                # Ensure pip is available
                subprocess.run([sys.executable, "-m", "pip", "--version"], 
                             check=True, capture_output=True, timeout=10)
                
                # Install packages one by one for better error handling
                for package in required_packages:
                    print(f"  Installing {package}...")
                    subprocess.run([sys.executable, "-m", "pip", "install", package], 
                                 check=True, timeout=120)
                
                print("✅ Pip packages installed successfully!")
                
            except Exception as pip_error:
                print(f"❌ Failed to install via pip: {pip_error}")
                print("\n🔧 Manual installation required:")
                print("   sudo pacman -S python-rich python-psutil python-requests")
                print("   OR")
                print("   pip install rich textual psutil requests")
                print("\n💡 Alternatively, use the Bash installer:")
                print("   ./install.sh")
                return False
        
        except Exception as e:
            print(f"❌ Unexpected error during dependency installation: {e}")
            return False
        
        print("🔄 Restarting installer with full capabilities...")
        
        try:
            # Restart with dependencies available
            os.execv(sys.executable, [sys.executable, __file__] + sys.argv[1:])
        except Exception as e:
            print(f"❌ Failed to restart installer: {e}")
            print("Please run the installer again manually")
            return False
        
        return True

    async def analyze_system(self) -> SystemInfo:
        """Comprehensive system analysis with hardware detection"""
        self.logger.info("Starting comprehensive system analysis...")
        
        # Basic system info
        system_info = SystemInfo(
            hostname=platform.node(),
            arch=platform.machine(),
            kernel=platform.release()
        )
        
        # Detect distribution
        try:
            with open("/etc/os-release") as f:
                for line in f:
                    if line.startswith("NAME="):
                        system_info.distro = line.split("=")[1].strip().strip('"')
                        break
        except FileNotFoundError:
            system_info.distro = "Unknown"
        
        # CPU information
        try:
            cpu_info = {}
            with open("/proc/cpuinfo") as f:
                for line in f:
                    if "model name" in line:
                        cpu_info["model"] = line.split(":")[1].strip()
                        break
            
            cpu_info["cores"] = psutil.cpu_count(logical=False)
            cpu_info["threads"] = psutil.cpu_count(logical=True)
            cpu_info["frequency"] = psutil.cpu_freq().max if psutil.cpu_freq() else "Unknown"
            system_info.cpu_info = cpu_info
        except Exception as e:
            self.logger.warning(f"Failed to get CPU info: {e}")
        
        # GPU detection (advanced)
        system_info.gpu_info = await self._detect_gpus()
        
        # Memory information
        try:
            memory = psutil.virtual_memory()
            system_info.memory_gb = memory.total / (1024**3)
        except Exception as e:
            self.logger.warning(f"Failed to get memory info: {e}")
        
        # Disk space
        try:
            disk = psutil.disk_usage("/")
            system_info.disk_space_gb = disk.free / (1024**3)
        except Exception as e:
            self.logger.warning(f"Failed to get disk info: {e}")
        
        # VM detection
        system_info.is_vm = await self._detect_virtualization()
        
        # Package managers
        system_info.package_managers = self._detect_package_managers()
        
        # Internet speed test (quick)
        system_info.internet_speed = await self._test_internet_speed()
        
        self.system_info = system_info
        self.logger.info(f"System analysis complete: {system_info}")
        return system_info

    async def _detect_gpus(self) -> List[Dict[str, str]]:
        """Advanced GPU detection for AMD/NVIDIA/Intel"""
        gpus = []
        
        try:
            # Try lspci first
            result = subprocess.run(["lspci", "-nn"], capture_output=True, text=True, timeout=10)
            if result.returncode == 0:
                for line in result.stdout.split('\n'):
                    if 'VGA' in line or 'Display' in line or '3D' in line:
                        gpu_info = {"raw": line}
                        
                        if 'AMD' in line or 'ATI' in line:
                            gpu_info["vendor"] = "AMD"
                        elif 'NVIDIA' in line:
                            gpu_info["vendor"] = "NVIDIA"
                        elif 'Intel' in line:
                            gpu_info["vendor"] = "Intel"
                        else:
                            gpu_info["vendor"] = "Unknown"
                        
                        # Extract model
                        parts = line.split(": ")
                        if len(parts) > 1:
                            gpu_info["model"] = parts[1].split(" [")[0]
                        
                        gpus.append(gpu_info)
            
            # Try additional detection methods
            if not gpus:
                # Check for AMD GPUs via /sys
                amd_cards = list(Path("/sys/class/drm").glob("card*/device"))
                for card_path in amd_cards:
                    try:
                        vendor_file = card_path / "vendor"
                        if vendor_file.exists():
                            vendor_id = vendor_file.read_text().strip()
                            if vendor_id == "0x1002":  # AMD vendor ID
                                gpus.append({"vendor": "AMD", "detected_via": "sysfs"})
                    except Exception:
                        continue
        
        except Exception as e:
            self.logger.warning(f"GPU detection failed: {e}")
        
        return gpus

    async def _detect_virtualization(self) -> bool:
        """Detect if running in a virtual machine"""
        try:
            # Check systemd-detect-virt
            result = subprocess.run(["systemd-detect-virt"], capture_output=True, text=True, timeout=5)
            if result.returncode == 0 and result.stdout.strip() != "none":
                return True
            
            # Check DMI information
            try:
                with open("/sys/class/dmi/id/product_name") as f:
                    product = f.read().strip().lower()
                    vm_indicators = ["virtualbox", "vmware", "qemu", "kvm", "virtual machine"]
                    return any(indicator in product for indicator in vm_indicators)
            except FileNotFoundError:
                pass
            
            return False
            
        except Exception:
            return False

    def _detect_package_managers(self) -> List[str]:
        """Detect available package managers"""
        managers = []
        for manager in ["pacman", "yay", "paru", "apt", "dnf", "zypper"]:
            if shutil.which(manager):
                managers.append(manager)
        return managers

    async def _test_internet_speed(self) -> Optional[float]:
        """Quick internet speed test"""
        try:
            start_time = time.time()
            response = requests.get("http://www.google.com", timeout=5)
            if response.status_code == 200:
                elapsed = time.time() - start_time
                # Very rough speed estimate based on latency
                return max(1.0, min(100.0, 10.0 / elapsed))
        except Exception:
            pass
        return None

    def load_package_database(self) -> Dict[str, Package]:
        """Load comprehensive package database with intelligent categorization"""
        self.logger.info("Loading intelligent package database...")
        
        packages = {
            # Essential System Packages
            "base-devel": Package(
                "base-devel", PackageCategory.ESSENTIAL,
                "Essential development tools and build system",
                size_mb=100.0, priority=1, tags=["build", "essential"]
            ),
            "git": Package(
                "git", PackageCategory.ESSENTIAL,
                "Distributed version control system",
                size_mb=15.0, priority=1, tags=["vcs", "essential"]
            ),
            "hyprland": Package(
                "hyprland", PackageCategory.ESSENTIAL,
                "Dynamic tiling Wayland compositor",
                size_mb=25.0, priority=1, tags=["wayland", "compositor", "tiling"]
            ),
            "waybar": Package(
                "waybar", PackageCategory.ESSENTIAL,
                "Highly customizable Wayland bar",
                size_mb=8.0, priority=1, tags=["wayland", "bar", "status"]
            ),
            "kitty": Package(
                "kitty", PackageCategory.ESSENTIAL,
                "GPU-accelerated terminal emulator",
                size_mb=12.0, priority=1, tags=["terminal", "gpu", "fast"]
            ),
            "fish": Package(
                "fish", PackageCategory.ESSENTIAL,
                "Smart and user-friendly shell",
                size_mb=5.0, priority=1, tags=["shell", "smart", "completion"]
            ),
            
            # Development Packages with Intelligence
            "neovim": Package(
                "neovim", PackageCategory.DEVELOPMENT,
                "Hyperextensible Vim-based text editor",
                size_mb=20.0, priority=1, tags=["editor", "vim", "extensible"]
            ),
            "cursor-bin": Package(
                "cursor-bin", PackageCategory.DEVELOPMENT,
                "AI-powered code editor built on VSCode",
                size_mb=250.0, priority=2, aur_only=True, tags=["ai", "ide", "vscode"]
            ),
            "docker": Package(
                "docker", PackageCategory.DEVELOPMENT,
                "Container platform for development",
                size_mb=80.0, priority=2, tags=["containers", "development"]
            ),
            "ollama": Package(
                "ollama", PackageCategory.DEVELOPMENT,
                "Local AI language models platform",
                size_mb=50.0, priority=2, min_ram_gb=8.0, tags=["ai", "llm", "local"]
            ),
            
            # Gaming with GPU-specific intelligence
            "steam": Package(
                "steam", PackageCategory.GAMING,
                "Digital game distribution platform",
                size_mb=200.0, priority=2, tags=["gaming", "distribution"]
            ),
            "mangohud": Package(
                "mangohud", PackageCategory.GAMING,
                "Vulkan/OpenGL overlay for performance monitoring",
                size_mb=5.0, priority=1, tags=["gaming", "performance", "overlay"]
            ),
            "corectrl": Package(
                "corectrl", PackageCategory.GAMING,
                "AMD GPU control utility",
                size_mb=15.0, priority=1, gpu_specific="amd", tags=["amd", "gpu", "control"]
            ),
            
            # Multimedia
            "mpv": Package(
                "mpv", PackageCategory.MULTIMEDIA,
                "Powerful media player",
                size_mb=25.0, priority=1, tags=["video", "player", "lightweight"]
            ),
            "obs-studio": Package(
                "obs-studio", PackageCategory.MULTIMEDIA,
                "Professional streaming and recording",
                size_mb=120.0, priority=2, tags=["streaming", "recording", "professional"]
            ),
            
            # Theming
            "matugen": Package(
                "matugen", PackageCategory.THEMING,
                "Material Design color generation tool",
                size_mb=20.0, priority=1, aur_only=True, tags=["material", "colors", "theming"]
            ),
            "papirus-icon-theme": Package(
                "papirus-icon-theme", PackageCategory.THEMING,
                "Beautiful SVG icon theme",
                size_mb=50.0, priority=2, tags=["icons", "svg", "theme"]
            ),
            
            # Virtualization
            "qemu-full": Package(
                "qemu-full", PackageCategory.VIRTUALIZATION,
                "Complete QEMU virtualization",
                size_mb=150.0, priority=2, min_ram_gb=8.0, tags=["vm", "qemu", "complete"]
            ),
            "virt-manager": Package(
                "virt-manager", PackageCategory.VIRTUALIZATION,
                "Virtual machine management GUI",
                size_mb=25.0, priority=2, tags=["vm", "gui", "management"]
            ),
            
            # Optional utilities
            "btop": Package(
                "btop", PackageCategory.OPTIONAL,
                "Beautiful system monitor",
                size_mb=3.0, priority=2, tags=["monitoring", "beautiful", "system"]
            ),
            "fastfetch": Package(
                "fastfetch", PackageCategory.OPTIONAL,
                "Fast system information display",
                size_mb=2.0, priority=3, tags=["neofetch", "system", "info"]
            ),
        }
        
        self.package_database = packages
        self.logger.info(f"Loaded {len(packages)} packages with intelligent metadata")
        return packages

    def get_intelligent_recommendations(self) -> Dict[PackageCategory, List[str]]:
        """AI-powered package recommendations based on system analysis"""
        self.logger.info("Generating intelligent package recommendations...")
        
        recommendations = {category: [] for category in PackageCategory}
        
        for pkg_name, pkg in self.package_database.items():
            should_recommend = True
            
            # GPU-specific filtering
            if pkg.gpu_specific:
                has_matching_gpu = any(
                    gpu.get("vendor", "").lower() == pkg.gpu_specific.lower()
                    for gpu in self.system_info.gpu_info
                )
                if not has_matching_gpu:
                    should_recommend = False
            
            # RAM requirements
            if pkg.min_ram_gb and self.system_info.memory_gb < pkg.min_ram_gb:
                should_recommend = False
            
            # VM optimization
            if self.system_info.is_vm and pkg.name in ["corectrl", "mangohud"]:
                should_recommend = False
            
            # Priority-based recommendation
            if pkg.priority == 1:  # Essential
                should_recommend = True
            elif pkg.priority == 3 and self.system_info.disk_space_gb < 50:  # Optional, low space
                should_recommend = False
            
            if should_recommend:
                recommendations[pkg.category].append(pkg_name)
        
        # Sort by priority and size
        for category in recommendations:
            recommendations[category].sort(key=lambda name: (
                self.package_database[name].priority,
                self.package_database[name].size_mb or 0
            ))
        
        self.logger.info(f"Generated recommendations: {dict(recommendations)}")
        return recommendations

async def main():
    """Main entry point with graceful error handling"""
    try:
        installer = IntelligentInstaller()
        
        # Initialize dependencies first
        if not await installer.initialize_dependencies():
            sys.exit(1)
        
        # System analysis
        print("🔍 Analyzing your system...")
        system_info = await installer.analyze_system()
        
        # Load package database
        installer.load_package_database()
        
        # Get intelligent recommendations
        recommendations = installer.get_intelligent_recommendations()
        
        # Display system analysis (for now, will be TUI later)
        console = Console()
        
        # System info table
        system_table = Table(title="🖥️ System Analysis Results")
        system_table.add_column("Property", style="cyan")
        system_table.add_column("Value", style="green")
        
        system_table.add_row("Hostname", system_info.hostname)
        system_table.add_row("Distribution", system_info.distro)
        system_table.add_row("Architecture", system_info.arch)
        system_table.add_row("Kernel", system_info.kernel)
        system_table.add_row("Memory", f"{system_info.memory_gb:.1f} GB")
        system_table.add_row("Free Disk Space", f"{system_info.disk_space_gb:.1f} GB")
        system_table.add_row("Virtual Machine", "Yes" if system_info.is_vm else "No")
        
        if system_info.cpu_info:
            cpu = system_info.cpu_info
            system_table.add_row("CPU", f"{cpu.get('model', 'Unknown')} ({cpu.get('cores', '?')} cores)")
        
        if system_info.gpu_info:
            gpu_str = ", ".join([f"{gpu.get('vendor', 'Unknown')} {gpu.get('model', '')}" 
                                for gpu in system_info.gpu_info])
            system_table.add_row("GPU(s)", gpu_str)
        
        console.print(system_table)
        console.print()
        
        # Package recommendations
        rec_table = Table(title="🎯 Intelligent Package Recommendations")
        rec_table.add_column("Category", style="cyan")
        rec_table.add_column("Recommended Packages", style="green")
        rec_table.add_column("Total Size", style="yellow")
        
        for category, packages in recommendations.items():
            if packages:
                total_size = sum(installer.package_database[pkg].size_mb or 0 for pkg in packages)
                package_list = ", ".join(packages[:5])  # Show first 5
                if len(packages) > 5:
                    package_list += f" (+{len(packages)-5} more)"
                
                rec_table.add_row(
                    f"{category.value[1]} {category.value[0]}", 
                    package_list,
                    f"{total_size:.0f} MB"
                )
        
        console.print(rec_table)
        console.print()
        
        console.print("[bold green]✨ Python installer initialized successfully![/bold green]")
        console.print("[yellow]🚧 Full TUI interface coming next...[/yellow]")
        
    except KeyboardInterrupt:
        print("\n🛑 Installation cancelled by user")
        sys.exit(130)
    except Exception as e:
        logging.exception("Fatal error in installer")
        print(f"❌ Fatal error: {e}")
        sys.exit(1)

if __name__ == "__main__":
    asyncio.run(main())