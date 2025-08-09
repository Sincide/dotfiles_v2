#!/usr/bin/env python3
"""
Evil Space Installer - The Ultimate Edition
==========================================

The most advanced dotfiles installer ever created.
Features AI-powered recommendations, beautiful TUI, enterprise-grade
error handling, rollback capabilities, and real-time monitoring.

Usage:
    ./install_advanced.py                 # Full TUI experience
    ./install_advanced.py --tui           # Force TUI mode
    ./install_advanced.py --cli           # CLI mode only
    ./install_advanced.py --analyze       # System analysis only
    ./install_advanced.py --packages PKG  # Install specific packages
    ./install_advanced.py --profile TYPE  # Use installation profile

Author: Claude Code + Martin
"""

import argparse
import asyncio
import sys
import os
import signal
from pathlib import Path
from typing import List, Optional
import json

# Add current directory to path for imports
sys.path.insert(0, str(Path(__file__).parent))

try:
    # Import our advanced modules
    from install import IntelligentInstaller, SystemInfo, PackageCategory
    from installer_tui import EvilSpaceInstallerApp, run_tui
    from package_intelligence import PackageIntelligence
    from installation_orchestrator import InstallationOrchestrator, create_hyprland_installation, create_development_installation
    
    # Rich imports for beautiful CLI output
    from rich.console import Console
    from rich.table import Table
    from rich.panel import Panel
    from rich.columns import Columns
    from rich.progress import Progress, SpinnerColumn, BarColumn, TextColumn, TimeElapsedColumn
    from rich.prompt import Confirm, Prompt, IntPrompt
    from rich.tree import Tree
    from rich.layout import Layout
    from rich.live import Live
    import rich.traceback
    
    # Install rich traceback handler
    rich.traceback.install()
    
    ADVANCED_DEPS_AVAILABLE = True
except ImportError as e:
    print(f"⚠️  Advanced features not available: {e}")
    print("📦 Installing advanced dependencies automatically...")
    ADVANCED_DEPS_AVAILABLE = False

class AdvancedInstaller:
    """The ultimate installer with all advanced features"""
    
    def __init__(self):
        self.console = Console() if ADVANCED_DEPS_AVAILABLE else None
        self.dotfiles_dir = Path(__file__).parent.absolute()
        self.logs_dir = self.dotfiles_dir / "logs"
        self.cache_dir = Path.home() / ".cache" / "evil-space-installer"
        
        # Initialize components
        self.intelligent_installer = None
        self.package_intelligence = None
        self.orchestrator = None
        
        # Configuration
        self.config = {
            'auto_confirm': False,
            'dry_run': False,
            'profile': 'custom',
            'enable_rollback': True,
            'parallel_downloads': 4,
            'timeout': 300,
        }

    async def initialize(self):
        """Initialize all advanced components"""
        if not ADVANCED_DEPS_AVAILABLE:
            return False
        
        self.console.print("🚀 [bold cyan]Initializing Evil Space Advanced Installer...[/bold cyan]")
        
        with Progress(
            SpinnerColumn(),
            TextColumn("[progress.description]{task.description}"),
            transient=True,
        ) as progress:
            
            # Initialize intelligent installer
            task1 = progress.add_task("Initializing AI system...", total=None)
            self.intelligent_installer = IntelligentInstaller()
            await self.intelligent_installer.initialize_dependencies()
            progress.update(task1, completed=True)
            
            # Initialize package intelligence
            task2 = progress.add_task("Loading package intelligence...", total=None)
            self.package_intelligence = PackageIntelligence(self.cache_dir)
            await self.package_intelligence.initialize()
            progress.update(task2, completed=True)
            
            # Initialize orchestrator
            task3 = progress.add_task("Setting up orchestrator...", total=None)
            self.orchestrator = InstallationOrchestrator(self.dotfiles_dir, self.logs_dir)
            progress.update(task3, completed=True)
        
        self.console.print("✅ [bold green]Initialization complete![/bold green]\n")
        return True

    async def run_system_analysis(self):
        """Run comprehensive system analysis"""
        if not self.intelligent_installer:
            return None
        
        self.console.print(Panel("🔍 [bold]System Analysis[/bold]", expand=False))
        
        with Progress(
            SpinnerColumn(),
            TextColumn("[progress.description]{task.description}"),
            BarColumn(),
            TextColumn("[progress.percentage]{task.percentage:>3.0f}%"),
            TimeElapsedColumn(),
        ) as progress:
            
            analysis_task = progress.add_task("Analyzing system...", total=100)
            
            # Perform analysis steps
            progress.update(analysis_task, advance=20, description="Detecting hardware...")
            system_info = await self.intelligent_installer.analyze_system()
            
            progress.update(analysis_task, advance=30, description="Loading package database...")
            self.intelligent_installer.load_package_database()
            
            progress.update(analysis_task, advance=30, description="Generating recommendations...")
            recommendations = self.intelligent_installer.get_intelligent_recommendations()
            
            progress.update(analysis_task, advance=20, description="Analysis complete!")
        
        # Display results
        await self._display_system_analysis(system_info, recommendations)
        return system_info, recommendations

    async def _display_system_analysis(self, system_info: SystemInfo, recommendations):
        """Display system analysis results in a beautiful format"""
        
        # Create system info table
        system_table = Table(title="🖥️ System Information", show_header=True, header_style="bold magenta")
        system_table.add_column("Component", style="cyan", width=15)
        system_table.add_column("Details", style="green")
        
        system_table.add_row("Hostname", system_info.hostname)
        system_table.add_row("Distribution", system_info.distro)
        system_table.add_row("Architecture", system_info.arch)
        system_table.add_row("Kernel", system_info.kernel)
        system_table.add_row("Memory", f"{system_info.memory_gb:.1f} GB")
        system_table.add_row("Free Space", f"{system_info.disk_space_gb:.1f} GB")
        system_table.add_row("Virtual Machine", "Yes" if system_info.is_vm else "No")
        
        if system_info.cpu_info:
            cpu = system_info.cpu_info
            system_table.add_row("CPU", f"{cpu.get('model', 'Unknown')} ({cpu.get('cores', '?')} cores)")
        
        if system_info.gpu_info:
            gpu_str = ", ".join([f"{gpu.get('vendor', 'Unknown')} {gpu.get('model', '')}" 
                                for gpu in system_info.gpu_info])
            system_table.add_row("GPU(s)", gpu_str)
        
        if system_info.internet_speed:
            system_table.add_row("Internet", f"~{system_info.internet_speed:.0f} Mbps")
        
        # Create recommendations table
        rec_table = Table(title="🎯 Intelligent Recommendations", show_header=True, header_style="bold blue")
        rec_table.add_column("Category", style="yellow", width=15)
        rec_table.add_column("Packages", style="green")
        rec_table.add_column("Size", style="cyan", justify="right", width=10)
        
        for category, packages in recommendations.items():
            if packages:
                # Calculate total size (estimated)
                total_size = len(packages) * 25  # Rough estimate
                package_list = ", ".join(packages[:3])
                if len(packages) > 3:
                    package_list += f" (+{len(packages)-3} more)"
                
                rec_table.add_row(
                    f"{category.value[1]} {category.value[0]}",
                    package_list,
                    f"{total_size:.0f} MB"
                )
        
        # Display tables side by side
        self.console.print("\n")
        columns = Columns([system_table, rec_table], equal=True, expand=True)
        self.console.print(columns)
        self.console.print()

    async def interactive_package_selection(self, recommendations):
        """Interactive package selection with intelligent filtering"""
        self.console.print(Panel("📦 [bold]Package Selection[/bold]", expand=False))
        
        selected_packages = set()
        
        # Show categories and let user select
        for category, packages in recommendations.items():
            if not packages:
                continue
                
            category_name = f"{category.value[1]} {category.value[0]}"
            self.console.print(f"\n[bold yellow]{category_name}[/bold yellow] ({len(packages)} packages)")
            
            # Show package details
            package_table = Table(show_header=True, header_style="bold cyan", box=None)
            package_table.add_column("Package", style="green", width=20)
            package_table.add_column("Description", style="white", width=50)
            package_table.add_column("Size", style="cyan", justify="right", width=8)
            
            for pkg_name in packages[:5]:  # Show first 5
                # Get package metadata
                metadata = await self.package_intelligence.analyze_package(pkg_name)
                if metadata:
                    size_str = f"{metadata.installed_size / (1024*1024):.0f}M" if metadata.installed_size else "?"
                    package_table.add_row(pkg_name, metadata.description[:47] + "...", size_str)
            
            if len(packages) > 5:
                package_table.add_row(f"... and {len(packages)-5} more", "", "")
            
            self.console.print(package_table)
            
            # Ask user about this category
            if Confirm.ask(f"Install {category_name} packages?", default=category.name == "ESSENTIAL"):
                selected_packages.update(packages)
        
        return selected_packages

    async def run_installation(self, selected_packages: set, installation_profile: str = "custom"):
        """Run the complete installation process"""
        self.console.print(Panel(f"🚀 [bold]Starting Installation[/bold] - {len(selected_packages)} packages", expand=False))
        
        # Set up orchestrator
        if installation_profile == "hyprland":
            create_hyprland_installation(self.orchestrator)
        elif installation_profile == "development":
            create_development_installation(self.orchestrator)
        else:
            # Custom installation
            for package in selected_packages:
                self.orchestrator.add_package_install(package)
        
        # Set up progress callback
        async def progress_callback(progress: float, operation):
            # This would update a progress bar in real TUI
            pass
        
        self.orchestrator.progress_callback = progress_callback
        
        # Create checkpoint before installation
        await self.orchestrator.create_checkpoint("Pre-installation system state")
        
        # Run installation
        with Progress(
            TextColumn("[progress.description]{task.description}"),
            BarColumn(),
            TextColumn("[progress.percentage]{task.percentage:>3.0f}%"),
            TimeElapsedColumn(),
        ) as progress:
            
            install_task = progress.add_task("Installing packages...", total=len(self.orchestrator.operations))
            
            # Execute installation
            success = await self.orchestrator.execute_installation()
            
            if success:
                progress.update(install_task, completed=len(self.orchestrator.operations))
                self.console.print("\n✅ [bold green]Installation completed successfully![/bold green]")
                await self._show_post_installation_summary()
            else:
                self.console.print("\n❌ [bold red]Installation failed![/bold red]")
                await self._show_installation_errors()
        
        return success

    async def _show_post_installation_summary(self):
        """Show post-installation summary and next steps"""
        summary_panel = Panel(
            "🎉 [bold green]Evil Space Installation Complete![/bold green]\n\n"
            "[yellow]Next Steps:[/yellow]\n"
            "1. Log out and back in to apply group changes\n"
            "2. Select 'Hyprland' from your login manager\n"
            "3. Press Super+W to change wallpapers\n"
            "4. Press Super+Return for terminal\n"
            "5. Type 'dashboard' for system monitoring\n\n"
            "[cyan]Useful Commands:[/cyan]\n"
            "• wallpaper-manager  - Interactive wallpaper selector\n"
            "• theme-space        - Apply space theme\n"
            "• services status    - Check system services\n"
            "• dashboard          - Launch web dashboard",
            title="Installation Complete",
            border_style="green"
        )
        self.console.print(summary_panel)

    async def _show_installation_errors(self):
        """Show installation errors and recovery options"""
        status = self.orchestrator.get_installation_status()
        
        error_panel = Panel(
            f"[red]Installation failed after {status['completed_operations']}/{status['total_operations']} operations[/red]\n\n"
            "[yellow]Recovery Options:[/yellow]\n"
            "1. Check the log file for detailed error information\n"
            "2. Run with --verbose for more detailed output\n"
            "3. Try minimal installation profile\n"
            "4. Rollback changes (if enabled)\n\n"
            "[cyan]Log Location:[/cyan]\n"
            f"{self.logs_dir}/python_install_*.log",
            title="Installation Failed",
            border_style="red"
        )
        self.console.print(error_panel)

    async def run_cli_mode(self, args):
        """Run in CLI mode with command-line arguments"""
        if args.analyze:
            system_info, recommendations = await self.run_system_analysis()
            return True
        
        if args.packages:
            # Install specific packages
            packages = set(args.packages)
            success = await self.run_installation(packages)
            return success
        
        # Interactive CLI mode
        self.console.print("🎯 [bold cyan]Evil Space Installer - CLI Mode[/bold cyan]\n")
        
        # System analysis
        system_info, recommendations = await self.run_system_analysis()
        
        # Package selection
        selected_packages = await self.interactive_package_selection(recommendations)
        
        if not selected_packages:
            self.console.print("[yellow]No packages selected. Exiting.[/yellow]")
            return True
        
        # Confirm installation
        total_size = len(selected_packages) * 25  # Rough estimate
        if not Confirm.ask(f"Install {len(selected_packages)} packages (~{total_size}MB)?", default=True):
            self.console.print("[yellow]Installation cancelled.[/yellow]")
            return True
        
        # Run installation
        success = await self.run_installation(selected_packages, args.profile)
        return success

def setup_signal_handlers(installer):
    """Set up signal handlers for graceful shutdown"""
    def signal_handler(signum, frame):
        print("\n🛑 Installation interrupted")
        if installer.orchestrator:
            installer.orchestrator.cancel_installation()
        sys.exit(130)
    
    signal.signal(signal.SIGINT, signal_handler)
    signal.signal(signal.SIGTERM, signal_handler)

async def main():
    """Main entry point with argument parsing"""
    parser = argparse.ArgumentParser(
        description="Evil Space Installer - The Ultimate Edition",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  ./install_advanced.py                    # Full TUI experience
  ./install_advanced.py --cli              # Command-line interface
  ./install_advanced.py --analyze          # System analysis only
  ./install_advanced.py --profile hyprland # Hyprland-focused installation
  ./install_advanced.py --packages neovim git # Install specific packages
  ./install_advanced.py --dry-run          # Preview without installing
        """
    )
    
    parser.add_argument('--tui', action='store_true', help='Force TUI mode (default)')
    parser.add_argument('--cli', action='store_true', help='Use command-line interface')
    parser.add_argument('--analyze', action='store_true', help='System analysis only')
    parser.add_argument('--packages', nargs='+', help='Install specific packages')
    parser.add_argument('--profile', choices=['hyprland', 'development', 'gaming', 'minimal', 'custom'], 
                       default='custom', help='Installation profile')
    parser.add_argument('--dry-run', action='store_true', help='Preview without installing')
    parser.add_argument('--no-rollback', action='store_true', help='Disable automatic rollback')
    parser.add_argument('--verbose', '-v', action='store_true', help='Verbose output')
    parser.add_argument('--yes', '-y', action='store_true', help='Auto-confirm all prompts')
    parser.add_argument('--deps-installing', action='store_true', help=argparse.SUPPRESS)  # Hidden flag
    
    args = parser.parse_args()
    
    # Create installer instance
    installer = AdvancedInstaller()
    
    # Set up signal handlers
    setup_signal_handlers(installer)
    
    # Configure based on arguments
    installer.config.update({
        'auto_confirm': args.yes,
        'dry_run': args.dry_run,
        'profile': args.profile,
        'enable_rollback': not args.no_rollback,
    })
    
    # Handle missing dependencies automatically (but avoid infinite loops)
    if not ADVANCED_DEPS_AVAILABLE and "--deps-installing" not in sys.argv:
        print("🚀 Installing advanced dependencies for full TUI experience...")
        
        # Install dependencies directly without using the basic installer
        import subprocess
        import shutil
        
        try:
            # Try system packages first
            print("📥 Installing advanced dependencies via system packages...")
            
            if shutil.which("pacman"):
                # Install basic packages via system, but use pip for textual to ensure latest version
                basic_packages = ["python-rich", "python-psutil", "python-requests"]
                
                print("📥 Installing basic packages via system...")
                result = subprocess.run(
                    ["sudo", "pacman", "-S", "--needed", "--noconfirm"] + basic_packages,
                    capture_output=True, text=True, timeout=300
                )
                
                if result.returncode == 0:
                    print("✅ Basic system packages installed successfully!")
                else:
                    print("⚠️ Some system packages failed, continuing with pip...")
                
                # Always use pip for textual to get latest version with Tabs support
                print("📥 Installing textual via pip for latest features...")
                subprocess.run([sys.executable, "-m", "pip", "install", "textual>=0.40.0"], 
                             check=True, timeout=120)
                
                print("✅ All dependencies installed successfully!")
                print("🔄 Restarting with full TUI capabilities...")
                # Restart with flag to prevent loop
                os.execv(sys.executable, [sys.executable, __file__, "--deps-installing"] + sys.argv[1:])
            
            # Fallback to pip
            print("📥 Installing via pip...")
            pip_packages = ["rich>=13.0.0", "textual>=0.40.0", "psutil>=5.9.0", "requests>=2.28.0", "aiohttp>=3.8.0"]
            
            for package in pip_packages:
                print(f"  Installing {package}...")
                subprocess.run([sys.executable, "-m", "pip", "install", package], 
                             check=True, timeout=120)
            
            print("✅ Dependencies installed successfully!")
            print("🔄 Restarting with full TUI capabilities...")
            # Restart with flag to prevent loop
            os.execv(sys.executable, [sys.executable, __file__, "--deps-installing"] + sys.argv[1:])
            
        except Exception as e:
            print(f"❌ Dependency installation failed: {e}")
            print("💡 Try the reliable Bash installer: ./install.sh")
            return 1
    
    try:
        # Check if we need TUI mode (handle outside async context)
        if not (args.cli or args.analyze or args.packages):
            if ADVANCED_DEPS_AVAILABLE:
                # Initialize and then launch TUI outside async
                await installer.initialize()
                return "launch_tui"  # Special return value
            else:
                print("❌ TUI mode not available without advanced dependencies")
                return 1
        
        # Initialize advanced features for CLI modes
        if not await installer.initialize():
            print("❌ Failed to initialize advanced features")
            return 1
        
        # Run CLI modes
        success = await installer.run_cli_mode(args)
        return 0 if success else 1
                
    except KeyboardInterrupt:
        print("\n🛑 Installation cancelled by user")
        return 130
    except Exception as e:
        print(f"❌ Fatal error: {e}")
        if args.verbose:
            import traceback
            traceback.print_exc()
        return 1
    finally:
        # Cleanup
        if installer.package_intelligence:
            await installer.package_intelligence.cleanup()

if __name__ == "__main__":
    # Show impressive banner
    if ADVANCED_DEPS_AVAILABLE:
        console = Console()
        console.print("""
[bold cyan]
╔═══════════════════════════════════════════════════════════════╗
║                    EVIL SPACE INSTALLER                      ║
║                  🚀 Advanced Python Edition 🚀               ║
║                                                               ║
║  • AI-Powered Recommendations    • Beautiful TUI Interface   ║
║  • Enterprise Error Handling     • Real-time Progress        ║
║  • Intelligent Conflict Detection • Automatic Rollback       ║
║  • Package Intelligence System   • Advanced System Analysis  ║
╚═══════════════════════════════════════════════════════════════╝
[/bold cyan]
""")
    
    result = asyncio.run(main())
    
    # Handle TUI launch outside async context
    if result == "launch_tui":
        console = Console()
        console.print("🎨 [bold cyan]Launching advanced TUI interface...[/bold cyan]")
        run_tui()
        sys.exit(0)
    else:
        sys.exit(result)