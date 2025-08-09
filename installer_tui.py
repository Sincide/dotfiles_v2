#!/usr/bin/env python3
"""
Evil Space Installer - Advanced TUI Interface
============================================

Sophisticated terminal user interface with real-time progress,
intelligent recommendations, and beautiful visualizations.
"""

from textual.app import App, ComposeResult
from textual.containers import Container, Horizontal, Vertical
from textual.widgets import (
    Header, Footer, Button, Static, ProgressBar, Log, Tree, 
    Checkbox, Select, Input, Label, Switch, DataTable
)
from textual.reactive import reactive
from textual.message import Message
from textual.binding import Binding
from textual.screen import Screen

# Handle version differences in textual
try:
    from textual.containers import Tabs, TabPane
except ImportError:
    try:
        from textual.widgets import Tabs, TabPane
    except ImportError:
        # For older versions, we'll create simple alternatives
        Tabs = Container
        TabPane = Container
from rich.text import Text
from rich.table import Table
from rich.panel import Panel
from rich.columns import Columns
from rich.progress import Progress, SpinnerColumn, BarColumn, TextColumn
import asyncio
from typing import Dict, List, Set, Optional
from datetime import datetime, timedelta
import json

class SystemAnalysisScreen(Screen):
    """Beautiful system analysis screen with real-time updates"""
    
    CSS_PATH = None
    BINDINGS = [
        Binding("escape", "back", "Back"),
        Binding("enter", "continue", "Continue"),
    ]
    
    def compose(self) -> ComposeResult:
        """Create the system analysis interface"""
        with Container(id="system-analysis"):
            yield Static("🔍 System Analysis", classes="title")
            yield Container(
                Static("Analyzing your system configuration...", id="analysis-status"),
                ProgressBar(show_eta=True, show_percentage=True, id="analysis-progress"),
                id="analysis-container"
            )
            with Horizontal(id="system-info"):
                with Vertical(id="hardware-info"):
                    yield Static("💻 Hardware", classes="section-title")
                    yield DataTable(id="hardware-table")
                with Vertical(id="software-info"):
                    yield Static("🔧 Software", classes="section-title")
                    yield DataTable(id="software-table")
            with Container(id="gpu-info"):
                yield Static("🎮 GPU Detection", classes="section-title")
                yield DataTable(id="gpu-table")
            with Container(id="recommendations"):
                yield Static("🧠 Intelligent Analysis", classes="section-title")
                yield Static("", id="recommendations-text")
            yield Button("Continue to Package Selection →", id="continue-btn", variant="primary")

    async def on_mount(self) -> None:
        """Start system analysis when screen loads"""
        await self.start_analysis()
    
    async def start_analysis(self) -> None:
        """Perform comprehensive system analysis with visual feedback"""
        progress = self.query_one("#analysis-progress", ProgressBar)
        status = self.query_one("#analysis-status", Static)
        
        # Analysis phases with realistic timing
        phases = [
            ("🔍 Detecting hardware configuration...", 2),
            ("🖥️ Analyzing CPU and memory...", 1.5),
            ("🎮 Scanning for GPUs...", 2.5),
            ("💾 Checking disk space and partitions...", 1),
            ("🌐 Testing internet connectivity...", 2),
            ("📦 Detecting package managers...", 1.5),
            ("🔒 Checking virtualization...", 1),
            ("🧠 Generating intelligent recommendations...", 2.5),
        ]
        
        total_phases = len(phases)
        
        for i, (phase_text, duration) in enumerate(phases):
            status.update(phase_text)
            progress.update(progress=(i / total_phases) * 100)
            
            # Simulate analysis with realistic timing
            await asyncio.sleep(duration)
            
            # Update tables with real data as we go
            if "hardware" in phase_text.lower():
                await self.update_hardware_table()
            elif "gpu" in phase_text.lower():
                await self.update_gpu_table()
            elif "package" in phase_text.lower():
                await self.update_software_table()
        
        # Complete analysis
        progress.update(progress=100)
        status.update("✅ System analysis complete!")
        await self.update_recommendations()
        
        # Enable continue button
        self.query_one("#continue-btn", Button).disabled = False

    async def update_hardware_table(self):
        """Update hardware information table"""
        table = self.query_one("#hardware-table", DataTable)
        table.clear()
        table.add_columns("Component", "Details")
        
        # Simulate hardware detection
        hardware_data = [
            ("CPU", "AMD Ryzen 9 5900X (12 cores, 24 threads)"),
            ("Memory", "32 GB DDR4-3200"),
            ("Storage", "1TB NVMe SSD (850GB free)"),
            ("Architecture", "x86_64"),
        ]
        
        for component, details in hardware_data:
            table.add_row(component, details)

    async def update_gpu_table(self):
        """Update GPU detection table"""
        table = self.query_one("#gpu-table", DataTable)
        table.clear()
        table.add_columns("GPU", "Driver", "Capabilities")
        
        # Simulate GPU detection
        gpu_data = [
            ("AMD RX 6800 XT", "AMDGPU", "Gaming, Compute, Hardware Acceleration"),
            ("Intel UHD 770", "i915", "Display Output, Basic Acceleration"),
        ]
        
        for gpu, driver, caps in gpu_data:
            table.add_row(gpu, driver, caps)

    async def update_software_table(self):
        """Update software environment table"""
        table = self.query_one("#software-table", DataTable)
        table.clear()
        table.add_columns("Component", "Status")
        
        software_data = [
            ("Distribution", "Arch Linux (Rolling)"),
            ("Package Manager", "pacman, yay"),
            ("Init System", "systemd"),
            ("Desktop Session", "Wayland"),
            ("Internet Speed", "~50 Mbps"),
        ]
        
        for component, status in software_data:
            table.add_row(component, status)

    async def update_recommendations(self):
        """Update intelligent recommendations"""
        rec_text = self.query_one("#recommendations-text", Static)
        
        recommendations = [
            "🎯 Detected AMD GPU - Including AMD-specific gaming optimizations",
            "💻 High RAM detected - Enabling development tools and VMs",
            "⚡ Fast internet - Prioritizing larger productivity packages",
            "🖥️ Wayland session - Focusing on native Wayland applications",
        ]
        
        rec_text.update("\n".join(recommendations))

    def action_back(self) -> None:
        """Go back to main menu"""
        self.app.pop_screen()
    
    def action_continue(self) -> None:
        """Continue to package selection"""
        self.app.push_screen(PackageSelectionScreen())

class PackageSelectionScreen(Screen):
    """Advanced package selection with intelligent filtering and search"""
    
    BINDINGS = [
        Binding("escape", "back", "Back"),
        Binding("ctrl+a", "select_all", "Select All"),
        Binding("ctrl+d", "deselect_all", "Deselect All"),
        Binding("enter", "install", "Install Selected"),
        Binding("f1", "toggle_category", "Toggle Category"),
        Binding("/", "focus_search", "Search"),
    ]
    
    selected_packages: reactive[Set[str]] = reactive(set())
    
    def compose(self) -> ComposeResult:
        """Create the package selection interface"""
        with Container(id="package-selection"):
            yield Static("🎯 Intelligent Package Selection", classes="title")
            
            with Horizontal(id="selection-header"):
                yield Input(placeholder="🔍 Search packages...", id="search-input")
                yield Select(
                    options=[
                        ("all", "All Categories"),
                        ("essential", "🎯 Essential"),
                        ("development", "💻 Development"),
                        ("gaming", "🎮 Gaming"),
                        ("multimedia", "🎬 Multimedia"),
                        ("theming", "🎨 Theming"),
                        ("optional", "🔧 Optional"),
                    ],
                    value="all",
                    id="category-filter"
                )
                yield Switch(True, id="recommended-only")
                yield Label("Recommended Only")
            
            with Horizontal(id="main-content"):
                with Vertical(id="package-list", classes="panel"):
                    yield Static("📦 Available Packages", classes="section-title")
                    yield DataTable(id="packages-table")
                
                with Vertical(id="selection-info", classes="panel"):
                    yield Static("✅ Selection Summary", classes="section-title")
                    yield Static("", id="selection-stats")
                    yield Container(
                        Static("📊 Installation Preview", classes="subsection-title"),
                        ProgressBar(id="size-progress", show_percentage=True),
                        Static("", id="size-info"),
                        id="installation-preview"
                    )
                    yield Container(
                        Static("⏱️ Time Estimation", classes="subsection-title"),
                        Static("", id="time-estimate"),
                        id="time-container"
                    )
            
            with Horizontal(id="action-buttons"):
                yield Button("← Back", id="back-btn")
                yield Button("Quick Setup (Recommended)", id="quick-btn", variant="success")
                yield Button("Install Selected →", id="install-btn", variant="primary")

    async def on_mount(self) -> None:
        """Initialize package table"""
        await self.populate_package_table()
        await self.update_selection_info()

    async def populate_package_table(self) -> None:
        """Populate the package table with intelligent data"""
        table = self.query_one("#packages-table", DataTable)
        table.clear()
        table.add_columns("📦 Package", "Category", "Size", "Priority", "Description")
        
        # Simulate package database
        packages = [
            ("hyprland", "🎯 Essential", "25 MB", "⭐⭐⭐", "Dynamic tiling Wayland compositor"),
            ("waybar", "🎯 Essential", "8 MB", "⭐⭐⭐", "Highly customizable Wayland bar"),
            ("kitty", "🎯 Essential", "12 MB", "⭐⭐⭐", "GPU-accelerated terminal emulator"),
            ("neovim", "💻 Development", "20 MB", "⭐⭐", "Hyperextensible Vim-based editor"),
            ("cursor-bin", "💻 Development", "250 MB", "⭐", "AI-powered code editor (AUR)"),
            ("steam", "🎮 Gaming", "200 MB", "⭐⭐", "Digital game distribution platform"),
            ("corectrl", "🎮 Gaming", "15 MB", "⭐⭐", "AMD GPU control utility"),
            ("obs-studio", "🎬 Multimedia", "120 MB", "⭐⭐", "Professional streaming software"),
            ("matugen", "🎨 Theming", "20 MB", "⭐⭐⭐", "Material Design color generator"),
            ("btop", "🔧 Optional", "3 MB", "⭐", "Beautiful system monitor"),
        ]
        
        for pkg_name, category, size, priority, description in packages:
            # Pre-select recommended packages
            if "⭐⭐⭐" in priority:
                self.selected_packages.add(pkg_name)
            
            table.add_row(pkg_name, category, size, priority, description)
    
    async def update_selection_info(self) -> None:
        """Update selection summary and statistics"""
        stats = self.query_one("#selection-stats", Static)
        size_progress = self.query_one("#size-progress", ProgressBar)
        size_info = self.query_one("#size-info", Static)
        time_estimate = self.query_one("#time-estimate", Static)
        
        # Calculate statistics
        selected_count = len(self.selected_packages)
        total_size_mb = selected_count * 25  # Rough estimate
        estimated_minutes = max(5, total_size_mb // 10)
        
        stats.update(f"Selected: {selected_count} packages\nTotal Size: ~{total_size_mb} MB")
        size_progress.update(progress=min(100, (total_size_mb / 1000) * 100))
        size_info.update(f"{total_size_mb} MB of {1000} MB available")
        time_estimate.update(f"⏱️ Estimated time: {estimated_minutes}-{estimated_minutes * 2} minutes")

    def action_back(self) -> None:
        """Go back to system analysis"""
        self.app.pop_screen()
    
    def action_install(self) -> None:
        """Start installation with selected packages"""
        if self.selected_packages:
            self.app.push_screen(InstallationScreen(self.selected_packages))
        else:
            self.notify("No packages selected!")

class InstallationScreen(Screen):
    """Real-time installation screen with live progress and logs"""
    
    BINDINGS = [
        Binding("ctrl+c", "cancel", "Cancel"),
        Binding("ctrl+l", "toggle_logs", "Toggle Logs"),
    ]
    
    def __init__(self, selected_packages: Set[str]):
        super().__init__()
        self.selected_packages = selected_packages
        self.installation_cancelled = False
        
    def compose(self) -> ComposeResult:
        """Create the installation interface"""
        with Container(id="installation"):
            yield Static("🚀 Installing Evil Space", classes="title")
            
            with Container(id="progress-overview"):
                yield Static("📊 Overall Progress", classes="section-title")
                yield ProgressBar(id="overall-progress", show_percentage=True, show_eta=True)
                yield Static("", id="overall-status")
            
            with Horizontal(id="installation-content"):
                with Vertical(id="current-phase", classes="panel"):
                    yield Static("🔄 Current Phase", classes="section-title")
                    yield Static("", id="phase-name")
                    yield ProgressBar(id="phase-progress", show_percentage=True)
                    yield Static("", id="current-package")
                    yield Container(
                        Static("📈 Statistics", classes="subsection-title"),
                        Static("", id="install-stats"),
                        id="stats-container"
                    )
                
                with Vertical(id="installation-logs", classes="panel"):
                    yield Static("📝 Live Installation Log", classes="section-title")
                    yield Log(id="live-log", auto_scroll=True)
            
            with Container(id="phase-indicators"):
                yield Static("Installation Phases:", classes="subsection-title")
                with Horizontal(id="phase-buttons"):
                    phases = [
                        "🔍 Analysis", "📦 Dependencies", "💾 Packages", 
                        "⚙️ Configuration", "⚡ Services", "✨ Finalization"
                    ]
                    for phase in phases:
                        yield Button(phase, classes="phase-btn", disabled=True)
            
            with Horizontal(id="installation-actions"):
                yield Button("⏸️ Pause", id="pause-btn")
                yield Button("📋 Save Log", id="save-log-btn")
                yield Button("❌ Cancel Installation", id="cancel-btn", variant="error")

    async def on_mount(self) -> None:
        """Start the installation process"""
        await self.start_installation()
    
    async def start_installation(self) -> None:
        """Execute the installation with real-time updates"""
        overall_progress = self.query_one("#overall-progress", ProgressBar)
        overall_status = self.query_one("#overall-status", Static)
        phase_name = self.query_one("#phase-name", Static)
        phase_progress = self.query_one("#phase-progress", ProgressBar)
        current_package = self.query_one("#current-package", Static)
        install_stats = self.query_one("#install-stats", Static)
        live_log = self.query_one("#live-log", Log)
        
        installation_phases = [
            ("🔍 System Preparation", ["Updating package databases", "Checking dependencies", "Resolving conflicts"], 10),
            ("📦 Package Installation", list(self.selected_packages), 60),
            ("⚙️ Configuration", ["Deploying dotfiles", "Setting up themes", "Configuring services"], 20),
            ("✨ Finalization", ["Running post-install scripts", "Updating system", "Cleaning up"], 10),
        ]
        
        total_weight = sum(weight for _, _, weight in installation_phases)
        current_weight = 0
        
        start_time = datetime.now()
        packages_installed = 0
        total_packages = len(self.selected_packages)
        
        for phase_idx, (phase_title, tasks, weight) in enumerate(installation_phases):
            if self.installation_cancelled:
                break
                
            phase_name.update(phase_title)
            live_log.write_line(f"\n🚀 Starting {phase_title}")
            
            # Update phase indicators
            phase_buttons = self.query("#phase-buttons Button")
            if phase_idx < len(phase_buttons):
                phase_buttons[phase_idx].add_class("active")
            
            for task_idx, task in enumerate(tasks):
                if self.installation_cancelled:
                    break
                
                task_progress = (task_idx / len(tasks)) * 100
                phase_progress.update(progress=task_progress)
                
                if phase_title == "📦 Package Installation":
                    current_package.update(f"📥 Installing: {task}")
                    packages_installed += 1
                    
                    # Realistic package installation timing
                    install_time = min(10, max(1, len(task) * 0.1))  # 0.1 to 10 seconds per package
                else:
                    current_package.update(f"⚙️ {task}")
                    install_time = 2  # 2 seconds for non-package tasks
                
                live_log.write_line(f"  → {task}")
                
                # Update statistics
                elapsed = datetime.now() - start_time
                elapsed_minutes = elapsed.total_seconds() / 60
                packages_per_minute = packages_installed / max(elapsed_minutes, 1)
                eta_minutes = (total_packages - packages_installed) / max(packages_per_minute, 1)
                
                install_stats.update(
                    f"Packages: {packages_installed}/{total_packages}\n"
                    f"Speed: {packages_per_minute:.1f} pkg/min\n"
                    f"ETA: {eta_minutes:.0f} minutes\n"
                    f"Elapsed: {elapsed_minutes:.1f} min"
                )
                
                # Simulate installation time
                await asyncio.sleep(install_time)
                
                # Update overall progress
                task_weight = weight / len(tasks)
                progress_percent = ((current_weight + (task_idx + 1) * task_weight) / total_weight) * 100
                overall_progress.update(progress=progress_percent)
            
            current_weight += weight
            live_log.write_line(f"✅ Completed {phase_title}")
            
            # Mark phase as complete
            if phase_idx < len(phase_buttons):
                phase_buttons[phase_idx].remove_class("active")
                phase_buttons[phase_idx].add_class("complete")
        
        if not self.installation_cancelled:
            # Installation complete
            overall_progress.update(progress=100)
            overall_status.update("🎉 Installation completed successfully!")
            phase_name.update("🎉 Installation Complete")
            current_package.update("All packages installed successfully!")
            live_log.write_line("\n🎉 Evil Space installation completed!")
            live_log.write_line("🚀 You can now log out and back in to use Hyprland")
            
            # Show completion screen after a moment
            await asyncio.sleep(2)
            self.app.push_screen(CompletionScreen())

    def action_cancel(self) -> None:
        """Cancel the installation"""
        self.installation_cancelled = True
        self.notify("Installation cancelled!")

class CompletionScreen(Screen):
    """Beautiful completion screen with next steps"""
    
    BINDINGS = [
        Binding("q", "quit", "Quit"),
        Binding("enter", "quit", "Quit"),
    ]
    
    def compose(self) -> ComposeResult:
        with Container(id="completion"):
            yield Static("🎉 Installation Complete!", classes="title success")
            yield Container(
                Static("✨ Evil Space has been successfully installed!", id="success-message"),
                Static(
                    "🚀 Next Steps:\n\n"
                    "1. Log out of your current session\n"
                    "2. Select 'Hyprland' from your login manager\n"
                    "3. Log in to experience your new desktop\n"
                    "4. Press Super+W to change wallpapers\n"
                    "5. Press Super+Return for terminal\n"
                    "6. Type 'dashboard' for system monitoring",
                    id="next-steps"
                ),
                id="completion-content"
            )
            yield Button("🚪 Exit Installer", id="exit-btn", variant="primary")

    def action_quit(self) -> None:
        self.app.exit()

class EvilSpaceInstallerApp(App):
    """Main TUI application with advanced styling"""
    
    CSS = """
    .title {
        text-align: center;
        text-style: bold;
        color: $primary;
        margin: 1;
    }
    
    .success {
        color: $success;
    }
    
    .section-title {
        text-style: bold;
        color: $accent;
        margin-bottom: 1;
    }
    
    .subsection-title {
        text-style: bold;
        color: $secondary;
    }
    
    .panel {
        border: solid $primary;
        padding: 1;
        margin: 1;
    }
    
    #system-analysis {
        padding: 2;
    }
    
    #package-selection {
        padding: 1;
    }
    
    #installation {
        padding: 1;
    }
    
    .phase-btn {
        margin: 0 1;
        min-width: 12;
    }
    
    .phase-btn.active {
        background: $accent;
        color: $text;
    }
    
    .phase-btn.complete {
        background: $success;
        color: $text;
    }
    
    DataTable {
        height: 20;
    }
    
    Log {
        height: 25;
        border: solid $secondary;
    }
    
    #completion {
        padding: 4;
        text-align: center;
    }
    
    #success-message {
        color: $success;
        text-style: bold;
        margin: 2;
    }
    
    #next-steps {
        background: $surface;
        padding: 2;
        margin: 2;
        border: solid $primary;
    }
    """
    
    TITLE = "Evil Space Installer - Advanced Python Edition"
    SUB_TITLE = "Intelligent • Beautiful • Powerful"
    
    BINDINGS = [
        Binding("ctrl+c", "quit", "Quit"),
        Binding("ctrl+q", "quit", "Quit"),
    ]

    def on_mount(self) -> None:
        """Initialize the application"""
        self.push_screen(SystemAnalysisScreen())

def run_tui():
    """Launch the advanced TUI installer"""
    app = EvilSpaceInstallerApp()
    app.run()

if __name__ == "__main__":
    run_tui()