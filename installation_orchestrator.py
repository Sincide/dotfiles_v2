#!/usr/bin/env python3
"""
Evil Space Installation Orchestrator
===================================

Enterprise-grade installation system with rollback capabilities,
advanced error handling, recovery mechanisms, and state management.
"""

import asyncio
import json
import os
import shutil
import subprocess
from dataclasses import dataclass, field
from datetime import datetime, timedelta
from enum import Enum
from pathlib import Path
from typing import Dict, List, Set, Optional, Any, Callable
import logging
import tempfile
import sqlite3
import signal
import contextlib

class InstallationState(Enum):
    """Installation state tracking"""
    PENDING = "pending"
    RUNNING = "running"
    COMPLETED = "completed"
    FAILED = "failed"
    CANCELLED = "cancelled"
    ROLLED_BACK = "rolled_back"
    PAUSED = "paused"

class OperationType(Enum):
    """Types of installation operations"""
    PACKAGE_INSTALL = "package_install"
    FILE_COPY = "file_copy"
    SYMLINK_CREATE = "symlink_create"
    DIRECTORY_CREATE = "directory_create"
    SERVICE_ENABLE = "service_enable"
    COMMAND_EXECUTE = "command_execute"
    CONFIG_MODIFY = "config_modify"

@dataclass
class InstallationOperation:
    """Individual installation operation with rollback data"""
    id: str
    operation_type: OperationType
    description: str
    command: List[str] = field(default_factory=list)
    target_path: Optional[Path] = None
    backup_data: Optional[str] = None
    rollback_commands: List[str] = field(default_factory=list)
    dependencies: List[str] = field(default_factory=list)
    estimated_time: float = 30.0
    retry_count: int = 0
    max_retries: int = 3
    state: InstallationState = InstallationState.PENDING
    start_time: Optional[datetime] = None
    end_time: Optional[datetime] = None
    error_message: Optional[str] = None

@dataclass
class InstallationCheckpoint:
    """System checkpoint for rollback purposes"""
    id: str
    timestamp: datetime
    description: str
    package_state: Dict[str, str] = field(default_factory=dict)
    file_checksums: Dict[str, str] = field(default_factory=dict)
    service_states: Dict[str, bool] = field(default_factory=dict)
    system_config: Dict[str, Any] = field(default_factory=dict)

class InstallationOrchestrator:
    """Advanced installation orchestrator with enterprise features"""
    
    def __init__(self, dotfiles_dir: Path, logs_dir: Path):
        self.dotfiles_dir = dotfiles_dir
        self.logs_dir = logs_dir
        self.db_path = logs_dir / "installation.db"
        
        # State management
        self.operations: List[InstallationOperation] = []
        self.checkpoints: List[InstallationCheckpoint] = []
        self.current_operation_index = 0
        self.installation_id = datetime.now().strftime("%Y%m%d_%H%M%S")
        
        # Control flags
        self.should_cancel = False
        self.should_pause = False
        self.rollback_on_error = True
        self.dry_run = False
        
        # Callbacks
        self.progress_callback: Optional[Callable] = None
        self.error_callback: Optional[Callable] = None
        self.completion_callback: Optional[Callable] = None
        
        # Logging
        self.logger = logging.getLogger("InstallationOrchestrator")
        
        # Initialize database
        self._init_database()

    def _init_database(self):
        """Initialize SQLite database for persistent state tracking"""
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        
        with sqlite3.connect(self.db_path) as conn:
            conn.executescript("""
                CREATE TABLE IF NOT EXISTS installations (
                    id TEXT PRIMARY KEY,
                    start_time TEXT,
                    end_time TEXT,
                    state TEXT,
                    total_operations INTEGER,
                    completed_operations INTEGER,
                    error_message TEXT
                );
                
                CREATE TABLE IF NOT EXISTS operations (
                    id TEXT PRIMARY KEY,
                    installation_id TEXT,
                    operation_type TEXT,
                    description TEXT,
                    command TEXT,
                    target_path TEXT,
                    backup_data TEXT,
                    rollback_commands TEXT,
                    state TEXT,
                    start_time TEXT,
                    end_time TEXT,
                    error_message TEXT,
                    retry_count INTEGER,
                    FOREIGN KEY (installation_id) REFERENCES installations (id)
                );
                
                CREATE TABLE IF NOT EXISTS checkpoints (
                    id TEXT PRIMARY KEY,
                    installation_id TEXT,
                    timestamp TEXT,
                    description TEXT,
                    data TEXT,
                    FOREIGN KEY (installation_id) REFERENCES installations (id)
                );
            """)

    def add_operation(self, operation: InstallationOperation):
        """Add an operation to the installation queue"""
        operation.id = f"{self.installation_id}_{len(self.operations):03d}"
        self.operations.append(operation)
        self.logger.info(f"Added operation: {operation.description}")

    def add_package_install(self, package_name: str, estimated_time: float = 60.0):
        """Add a package installation operation"""
        operation = InstallationOperation(
            id="",  # Will be set by add_operation
            operation_type=OperationType.PACKAGE_INSTALL,
            description=f"Install package: {package_name}",
            command=["yay", "-S", "--needed", "--noconfirm", package_name],
            rollback_commands=["yay", "-Rns", "--noconfirm", package_name],
            estimated_time=estimated_time
        )
        self.add_operation(operation)

    def add_file_operation(self, source: Path, target: Path, operation_type: OperationType = OperationType.FILE_COPY):
        """Add a file operation (copy, symlink, etc.)"""
        if operation_type == OperationType.FILE_COPY:
            command = ["cp", "-r", str(source), str(target)]
            rollback_commands = ["rm", "-rf", str(target)]
        elif operation_type == OperationType.SYMLINK_CREATE:
            command = ["ln", "-sf", str(source), str(target)]
            rollback_commands = ["rm", "-f", str(target)]
        else:
            command = []
            rollback_commands = []
        
        operation = InstallationOperation(
            id="",
            operation_type=operation_type,
            description=f"{operation_type.value}: {source} -> {target}",
            command=command,
            target_path=target,
            rollback_commands=rollback_commands,
            estimated_time=5.0
        )
        self.add_operation(operation)

    def add_service_operation(self, service_name: str, enable: bool = True):
        """Add a service management operation"""
        if enable:
            command = ["systemctl", "--user", "enable", "--now", service_name]
            rollback_commands = ["systemctl", "--user", "disable", "--now", service_name]
            description = f"Enable service: {service_name}"
        else:
            command = ["systemctl", "--user", "disable", "--now", service_name]
            rollback_commands = ["systemctl", "--user", "enable", "--now", service_name]
            description = f"Disable service: {service_name}"
        
        operation = InstallationOperation(
            id="",
            operation_type=OperationType.SERVICE_ENABLE,
            description=description,
            command=command,
            rollback_commands=rollback_commands,
            estimated_time=10.0
        )
        self.add_operation(operation)

    async def create_checkpoint(self, description: str = "System checkpoint"):
        """Create a system checkpoint for rollback purposes"""
        self.logger.info(f"Creating checkpoint: {description}")
        
        checkpoint = InstallationCheckpoint(
            id=f"checkpoint_{len(self.checkpoints)}",
            timestamp=datetime.now(),
            description=description
        )
        
        try:
            # Capture installed packages
            result = await asyncio.create_subprocess_exec(
                'pacman', '-Qq',
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.DEVNULL
            )
            stdout, _ = await result.communicate()
            if result.returncode == 0:
                packages = stdout.decode().strip().split('\n')
                checkpoint.package_state = {pkg: "installed" for pkg in packages}
            
            # Capture service states
            result = await asyncio.create_subprocess_exec(
                'systemctl', '--user', 'list-unit-files', '--type=service', '--state=enabled',
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.DEVNULL
            )
            stdout, _ = await result.communicate()
            if result.returncode == 0:
                for line in stdout.decode().split('\n'):
                    if 'enabled' in line:
                        service = line.split()[0]
                        checkpoint.service_states[service] = True
            
            self.checkpoints.append(checkpoint)
            await self._save_checkpoint(checkpoint)
            
        except Exception as e:
            self.logger.error(f"Failed to create checkpoint: {e}")

    async def _save_checkpoint(self, checkpoint: InstallationCheckpoint):
        """Save checkpoint to database"""
        checkpoint_data = {
            'package_state': checkpoint.package_state,
            'file_checksums': checkpoint.file_checksums,
            'service_states': checkpoint.service_states,
            'system_config': checkpoint.system_config
        }
        
        with sqlite3.connect(self.db_path) as conn:
            conn.execute("""
                INSERT INTO checkpoints (id, installation_id, timestamp, description, data)
                VALUES (?, ?, ?, ?, ?)
            """, (
                checkpoint.id,
                self.installation_id,
                checkpoint.timestamp.isoformat(),
                checkpoint.description,
                json.dumps(checkpoint_data)
            ))

    async def execute_installation(self) -> bool:
        """Execute the complete installation with error handling"""
        self.logger.info(f"Starting installation {self.installation_id} with {len(self.operations)} operations")
        
        # Create initial checkpoint
        await self.create_checkpoint("Pre-installation checkpoint")
        
        # Save installation to database
        with sqlite3.connect(self.db_path) as conn:
            conn.execute("""
                INSERT INTO installations (id, start_time, state, total_operations, completed_operations)
                VALUES (?, ?, ?, ?, ?)
            """, (
                self.installation_id,
                datetime.now().isoformat(),
                InstallationState.RUNNING.value,
                len(self.operations),
                0
            ))
        
        try:
            # Execute operations sequentially
            for i, operation in enumerate(self.operations):
                if self.should_cancel:
                    await self._handle_cancellation()
                    return False
                
                while self.should_pause:
                    await asyncio.sleep(1)
                
                self.current_operation_index = i
                success = await self._execute_operation(operation)
                
                if not success:
                    if self.rollback_on_error:
                        await self._rollback_installation()
                    return False
                
                # Update progress
                if self.progress_callback:
                    progress = ((i + 1) / len(self.operations)) * 100
                    await self.progress_callback(progress, operation)
            
            # Mark installation as completed
            await self._mark_installation_complete()
            self.logger.info("Installation completed successfully")
            
            if self.completion_callback:
                await self.completion_callback(True)
            
            return True
            
        except Exception as e:
            self.logger.error(f"Installation failed with exception: {e}")
            if self.error_callback:
                await self.error_callback(e)
            
            if self.rollback_on_error:
                await self._rollback_installation()
            
            return False

    async def _execute_operation(self, operation: InstallationOperation) -> bool:
        """Execute a single operation with retry logic"""
        self.logger.info(f"Executing: {operation.description}")
        operation.start_time = datetime.now()
        operation.state = InstallationState.RUNNING
        
        for attempt in range(operation.max_retries + 1):
            try:
                if self.dry_run:
                    self.logger.info(f"[DRY RUN] Would execute: {' '.join(operation.command)}")
                    await asyncio.sleep(1)  # Simulate execution time
                    success = True
                else:
                    success = await self._run_operation_command(operation)
                
                if success:
                    operation.state = InstallationState.COMPLETED
                    operation.end_time = datetime.now()
                    await self._save_operation_state(operation)
                    return True
                else:
                    operation.retry_count += 1
                    if attempt < operation.max_retries:
                        wait_time = 2 ** attempt  # Exponential backoff
                        self.logger.warning(f"Operation failed, retrying in {wait_time}s (attempt {attempt + 1}/{operation.max_retries})")
                        await asyncio.sleep(wait_time)
                    else:
                        operation.state = InstallationState.FAILED
                        operation.end_time = datetime.now()
                        await self._save_operation_state(operation)
                        return False
                        
            except Exception as e:
                operation.error_message = str(e)
                self.logger.error(f"Operation exception: {e}")
                
                if attempt < operation.max_retries:
                    wait_time = 2 ** attempt
                    await asyncio.sleep(wait_time)
                else:
                    operation.state = InstallationState.FAILED
                    operation.end_time = datetime.now()
                    await self._save_operation_state(operation)
                    return False
        
        return False

    async def _run_operation_command(self, operation: InstallationOperation) -> bool:
        """Run the actual command for an operation"""
        if not operation.command:
            return True  # No command to run
        
        try:
            # Create backup if needed
            if operation.target_path and operation.target_path.exists():
                backup_data = operation.target_path.read_text() if operation.target_path.is_file() else None
                operation.backup_data = backup_data
            
            # Execute command
            process = await asyncio.create_subprocess_exec(
                *operation.command,
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.PIPE
            )
            
            stdout, stderr = await process.communicate()
            
            if process.returncode == 0:
                self.logger.debug(f"Command succeeded: {' '.join(operation.command)}")
                return True
            else:
                self.logger.error(f"Command failed: {' '.join(operation.command)}")
                self.logger.error(f"stderr: {stderr.decode()}")
                operation.error_message = stderr.decode()
                return False
                
        except Exception as e:
            self.logger.error(f"Failed to execute command: {e}")
            operation.error_message = str(e)
            return False

    async def _save_operation_state(self, operation: InstallationOperation):
        """Save operation state to database"""
        with sqlite3.connect(self.db_path) as conn:
            conn.execute("""
                INSERT OR REPLACE INTO operations 
                (id, installation_id, operation_type, description, command, target_path,
                 backup_data, rollback_commands, state, start_time, end_time, error_message, retry_count)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                operation.id,
                self.installation_id,
                operation.operation_type.value,
                operation.description,
                json.dumps(operation.command),
                str(operation.target_path) if operation.target_path else None,
                operation.backup_data,
                json.dumps(operation.rollback_commands),
                operation.state.value,
                operation.start_time.isoformat() if operation.start_time else None,
                operation.end_time.isoformat() if operation.end_time else None,
                operation.error_message,
                operation.retry_count
            ))

    async def _rollback_installation(self):
        """Rollback the installation to the last checkpoint"""
        self.logger.info("Starting installation rollback")
        
        # Rollback completed operations in reverse order
        completed_operations = [op for op in self.operations 
                              if op.state == InstallationState.COMPLETED]
        
        for operation in reversed(completed_operations):
            await self._rollback_operation(operation)
        
        # Restore from last checkpoint if available
        if self.checkpoints:
            await self._restore_from_checkpoint(self.checkpoints[-1])
        
        self.logger.info("Rollback completed")

    async def _rollback_operation(self, operation: InstallationOperation):
        """Rollback a single operation"""
        if not operation.rollback_commands:
            self.logger.warning(f"No rollback commands for operation: {operation.description}")
            return
        
        try:
            self.logger.info(f"Rolling back: {operation.description}")
            
            if self.dry_run:
                self.logger.info(f"[DRY RUN] Would rollback: {' '.join(operation.rollback_commands)}")
            else:
                process = await asyncio.create_subprocess_exec(
                    *operation.rollback_commands,
                    stdout=asyncio.subprocess.PIPE,
                    stderr=asyncio.subprocess.PIPE
                )
                
                stdout, stderr = await process.communicate()
                
                if process.returncode != 0:
                    self.logger.error(f"Rollback failed for {operation.description}: {stderr.decode()}")
                else:
                    self.logger.info(f"Successfully rolled back: {operation.description}")
            
            operation.state = InstallationState.ROLLED_BACK
            
        except Exception as e:
            self.logger.error(f"Exception during rollback of {operation.description}: {e}")

    async def _restore_from_checkpoint(self, checkpoint: InstallationCheckpoint):
        """Restore system state from a checkpoint"""
        self.logger.info(f"Restoring from checkpoint: {checkpoint.description}")
        
        try:
            # This would implement more sophisticated state restoration
            # For now, just log what would be restored
            self.logger.info(f"Would restore {len(checkpoint.package_state)} package states")
            self.logger.info(f"Would restore {len(checkpoint.service_states)} service states")
            
        except Exception as e:
            self.logger.error(f"Failed to restore from checkpoint: {e}")

    async def _handle_cancellation(self):
        """Handle installation cancellation"""
        self.logger.info("Installation cancellation requested")
        
        with sqlite3.connect(self.db_path) as conn:
            conn.execute("""
                UPDATE installations 
                SET state = ?, end_time = ?
                WHERE id = ?
            """, (
                InstallationState.CANCELLED.value,
                datetime.now().isoformat(),
                self.installation_id
            ))

    async def _mark_installation_complete(self):
        """Mark installation as completed in database"""
        with sqlite3.connect(self.db_path) as conn:
            conn.execute("""
                UPDATE installations 
                SET state = ?, end_time = ?, completed_operations = ?
                WHERE id = ?
            """, (
                InstallationState.COMPLETED.value,
                datetime.now().isoformat(),
                len(self.operations),
                self.installation_id
            ))

    def pause_installation(self):
        """Pause the installation"""
        self.should_pause = True
        self.logger.info("Installation paused")

    def resume_installation(self):
        """Resume the installation"""
        self.should_pause = False
        self.logger.info("Installation resumed")

    def cancel_installation(self):
        """Cancel the installation"""
        self.should_cancel = True
        self.logger.info("Installation cancellation requested")

    def get_installation_status(self) -> Dict[str, Any]:
        """Get current installation status"""
        completed = sum(1 for op in self.operations if op.state == InstallationState.COMPLETED)
        failed = sum(1 for op in self.operations if op.state == InstallationState.FAILED)
        
        return {
            'installation_id': self.installation_id,
            'total_operations': len(self.operations),
            'completed_operations': completed,
            'failed_operations': failed,
            'current_operation_index': self.current_operation_index,
            'is_paused': self.should_pause,
            'is_cancelled': self.should_cancel,
            'progress_percentage': (completed / len(self.operations)) * 100 if self.operations else 0
        }

# Factory functions for common installation patterns
def create_hyprland_installation(orchestrator: InstallationOrchestrator):
    """Create a complete Hyprland installation plan"""
    
    # Essential packages
    essential_packages = [
        'hyprland', 'waybar', 'dunst', 'rofi-wayland', 'kitty', 'fish',
        'grim', 'slurp', 'swappy', 'wl-clipboard'
    ]
    
    for package in essential_packages:
        orchestrator.add_package_install(package, estimated_time=30.0)
    
    # Configuration deployment
    dotfiles_dir = orchestrator.dotfiles_dir
    config_dir = Path.home() / ".config"
    
    config_mappings = [
        (dotfiles_dir / "config/wm/hypr", config_dir / "hypr"),
        (dotfiles_dir / "config/ui/waybar", config_dir / "waybar"),
        (dotfiles_dir / "config/ui/dunst", config_dir / "dunst"),
        (dotfiles_dir / "config/ui/rofi", config_dir / "rofi"),
        (dotfiles_dir / "config/editors/kitty", config_dir / "kitty"),
        (dotfiles_dir / "config/shell/fish", config_dir / "fish"),
    ]
    
    for source, target in config_mappings:
        orchestrator.add_file_operation(source, target, OperationType.SYMLINK_CREATE)
    
    # Services
    services = ['pipewire-pulse', 'wireplumber']
    for service in services:
        orchestrator.add_service_operation(service, enable=True)

def create_development_installation(orchestrator: InstallationOrchestrator):
    """Create a development-focused installation plan"""
    
    dev_packages = [
        'neovim', 'git', 'base-devel', 'docker', 'nodejs', 'npm', 
        'python', 'rust', 'go', 'ripgrep', 'fd', 'fzf'
    ]
    
    for package in dev_packages:
        orchestrator.add_package_install(package, estimated_time=45.0)
    
    # Development services
    orchestrator.add_service_operation('docker', enable=True)

# Example usage
async def main():
    """Test the installation orchestrator"""
    dotfiles_dir = Path.home() / "dotfiles"
    logs_dir = dotfiles_dir / "logs"
    
    orchestrator = InstallationOrchestrator(dotfiles_dir, logs_dir)
    orchestrator.dry_run = True  # Safe testing
    
    # Create test installation plan
    create_hyprland_installation(orchestrator)
    
    # Set up callbacks
    async def progress_callback(progress: float, operation: InstallationOperation):
        print(f"Progress: {progress:.1f}% - {operation.description}")
    
    async def error_callback(error: Exception):
        print(f"Installation error: {error}")
    
    orchestrator.progress_callback = progress_callback
    orchestrator.error_callback = error_callback
    
    # Execute installation
    success = await orchestrator.execute_installation()
    
    print(f"Installation {'succeeded' if success else 'failed'}")
    print(f"Final status: {orchestrator.get_installation_status()}")

if __name__ == "__main__":
    asyncio.run(main())