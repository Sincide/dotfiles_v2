#!/usr/bin/env python3
"""
Evil Space Package Intelligence System
=====================================

Advanced package analysis, conflict detection, dependency resolution,
and intelligent recommendations with real-time AUR integration.
"""

import asyncio
import aiohttp
import json
import re
import subprocess
from dataclasses import dataclass, field
from enum import Enum
from pathlib import Path
from typing import Dict, List, Set, Optional, Tuple, Any
import logging
import time
import hashlib

@dataclass
class PackageMetadata:
    """Comprehensive package metadata with AUR integration"""
    name: str
    version: Optional[str] = None
    description: str = ""
    upstream_url: Optional[str] = None
    maintainer: Optional[str] = None
    
    # Size and performance data
    installed_size: Optional[int] = None
    download_size: Optional[int] = None
    build_time_estimate: Optional[int] = None  # seconds
    
    # Dependencies and conflicts
    depends: List[str] = field(default_factory=list)
    makedepends: List[str] = field(default_factory=list)
    optdepends: List[str] = field(default_factory=list)
    conflicts: List[str] = field(default_factory=list)
    provides: List[str] = field(default_factory=list)
    replaces: List[str] = field(default_factory=list)
    
    # Classification
    groups: List[str] = field(default_factory=list)
    keywords: List[str] = field(default_factory=list)
    licenses: List[str] = field(default_factory=list)
    
    # Repository information
    repository: str = "unknown"  # core, extra, community, aur
    aur_votes: Optional[int] = None
    aur_popularity: Optional[float] = None
    last_modified: Optional[str] = None
    out_of_date: bool = False
    
    # System requirements
    architecture: List[str] = field(default_factory=list)
    min_kernel_version: Optional[str] = None
    
    # Installation metadata
    install_script: bool = False
    backup_files: List[str] = field(default_factory=list)
    
    # Intelligence scores
    recommendation_score: float = 0.0
    stability_score: float = 0.0
    security_score: float = 0.0
    maintenance_score: float = 0.0

class PackageIntelligence:
    """Advanced package analysis and recommendation system"""
    
    def __init__(self, cache_dir: Path):
        self.cache_dir = cache_dir
        self.cache_dir.mkdir(parents=True, exist_ok=True)
        self.logger = logging.getLogger("PackageIntelligence")
        
        # Caches
        self.package_cache: Dict[str, PackageMetadata] = {}
        self.dependency_graph: Dict[str, Set[str]] = {}
        self.conflict_map: Dict[str, Set[str]] = {}
        
        # AUR API session
        self.aur_session: Optional[aiohttp.ClientSession] = None
        
        # Intelligence databases
        self.security_db: Dict[str, List[str]] = {}
        self.performance_db: Dict[str, Dict[str, Any]] = {}
        self.compatibility_db: Dict[str, List[str]] = {}

    async def initialize(self):
        """Initialize the intelligence system"""
        self.logger.info("Initializing package intelligence system...")
        
        # Create aiohttp session for AUR queries
        self.aur_session = aiohttp.ClientSession(
            timeout=aiohttp.ClientTimeout(total=30),
            headers={'User-Agent': 'EvilSpaceInstaller/1.0'}
        )
        
        # Load cached data
        await self._load_caches()
        
        # Update package databases
        await self._update_package_databases()
        
        self.logger.info("Package intelligence system initialized")

    async def _load_caches(self):
        """Load cached package data"""
        cache_file = self.cache_dir / "package_cache.json"
        if cache_file.exists():
            try:
                with open(cache_file) as f:
                    data = json.load(f)
                    # Convert JSON back to PackageMetadata objects
                    for name, pkg_data in data.items():
                        self.package_cache[name] = PackageMetadata(**pkg_data)
                self.logger.info(f"Loaded {len(self.package_cache)} packages from cache")
            except Exception as e:
                self.logger.warning(f"Failed to load cache: {e}")

    async def _save_cache(self):
        """Save package cache to disk"""
        cache_file = self.cache_dir / "package_cache.json"
        try:
            # Convert PackageMetadata objects to JSON
            cache_data = {}
            for name, pkg in self.package_cache.items():
                cache_data[name] = {
                    'name': pkg.name,
                    'version': pkg.version,
                    'description': pkg.description,
                    'repository': pkg.repository,
                    'installed_size': pkg.installed_size,
                    'download_size': pkg.download_size,
                    'depends': pkg.depends,
                    'conflicts': pkg.conflicts,
                    'aur_votes': pkg.aur_votes,
                    'aur_popularity': pkg.aur_popularity,
                    'recommendation_score': pkg.recommendation_score,
                    # Add other important fields
                }
            
            with open(cache_file, 'w') as f:
                json.dump(cache_data, f, indent=2)
                
            self.logger.info(f"Saved {len(cache_data)} packages to cache")
        except Exception as e:
            self.logger.error(f"Failed to save cache: {e}")

    async def _update_package_databases(self):
        """Update local package databases"""
        try:
            # Update pacman database
            result = await asyncio.create_subprocess_exec(
                'sudo', 'pacman', '-Sy',
                stdout=asyncio.subprocess.DEVNULL,
                stderr=asyncio.subprocess.DEVNULL
            )
            await result.wait()
            
            # Update AUR database cache if yay is available
            if shutil.which('yay'):
                result = await asyncio.create_subprocess_exec(
                    'yay', '-Sy',
                    stdout=asyncio.subprocess.DEVNULL,
                    stderr=asyncio.subprocess.DEVNULL
                )
                await result.wait()
                
        except Exception as e:
            self.logger.warning(f"Failed to update package databases: {e}")

    async def analyze_package(self, package_name: str) -> Optional[PackageMetadata]:
        """Comprehensive package analysis with intelligence scoring"""
        if package_name in self.package_cache:
            return self.package_cache[package_name]
        
        self.logger.info(f"Analyzing package: {package_name}")
        
        # Try to get package info from multiple sources
        metadata = await self._get_package_metadata(package_name)
        if not metadata:
            return None
        
        # Enhance with AUR data if applicable
        if metadata.repository == "aur":
            await self._enhance_with_aur_data(metadata)
        
        # Calculate intelligence scores
        await self._calculate_intelligence_scores(metadata)
        
        # Cache the result
        self.package_cache[package_name] = metadata
        
        return metadata

    async def _get_package_metadata(self, package_name: str) -> Optional[PackageMetadata]:
        """Get package metadata from pacman/AUR"""
        try:
            # First try pacman
            result = await asyncio.create_subprocess_exec(
                'pacman', '-Si', package_name,
                stdout=asyncio.subprocess.PIPE,
                stderr=asyncio.subprocess.DEVNULL
            )
            stdout, _ = await result.communicate()
            
            if result.returncode == 0:
                return self._parse_pacman_info(stdout.decode(), package_name)
            
            # Try AUR if pacman fails
            if self.aur_session:
                return await self._get_aur_metadata(package_name)
                
        except Exception as e:
            self.logger.error(f"Failed to get metadata for {package_name}: {e}")
        
        return None

    def _parse_pacman_info(self, output: str, package_name: str) -> PackageMetadata:
        """Parse pacman -Si output into PackageMetadata"""
        metadata = PackageMetadata(name=package_name)
        
        lines = output.split('\n')
        for line in lines:
            line = line.strip()
            
            if line.startswith('Version'):
                metadata.version = line.split(':', 1)[1].strip()
            elif line.startswith('Description'):
                metadata.description = line.split(':', 1)[1].strip()
            elif line.startswith('Repository'):
                metadata.repository = line.split(':', 1)[1].strip()
            elif line.startswith('Installed Size'):
                size_str = line.split(':', 1)[1].strip()
                metadata.installed_size = self._parse_size(size_str)
            elif line.startswith('Download Size'):
                size_str = line.split(':', 1)[1].strip()
                metadata.download_size = self._parse_size(size_str)
            elif line.startswith('Depends On'):
                deps = line.split(':', 1)[1].strip()
                if deps != 'None':
                    metadata.depends = [dep.strip() for dep in deps.split()]
            elif line.startswith('Conflicts With'):
                conflicts = line.split(':', 1)[1].strip()
                if conflicts != 'None':
                    metadata.conflicts = [conf.strip() for conf in conflicts.split()]
            elif line.startswith('Licenses'):
                licenses = line.split(':', 1)[1].strip()
                metadata.licenses = [lic.strip() for lic in licenses.split()]
            elif line.startswith('Groups'):
                groups = line.split(':', 1)[1].strip()
                if groups != 'None':
                    metadata.groups = [group.strip() for group in groups.split()]
        
        return metadata

    async def _get_aur_metadata(self, package_name: str) -> Optional[PackageMetadata]:
        """Get package metadata from AUR API"""
        if not self.aur_session:
            return None
        
        try:
            url = f"https://aur.archlinux.org/rpc/?v=5&type=info&arg[]={package_name}"
            async with self.aur_session.get(url) as response:
                if response.status == 200:
                    data = await response.json()
                    if data.get('resultcount', 0) > 0:
                        aur_data = data['results'][0]
                        return self._parse_aur_data(aur_data)
        except Exception as e:
            self.logger.error(f"Failed to get AUR data for {package_name}: {e}")
        
        return None

    def _parse_aur_data(self, aur_data: Dict[str, Any]) -> PackageMetadata:
        """Parse AUR API response into PackageMetadata"""
        metadata = PackageMetadata(
            name=aur_data.get('Name', ''),
            version=aur_data.get('Version', ''),
            description=aur_data.get('Description', ''),
            upstream_url=aur_data.get('URL'),
            maintainer=aur_data.get('Maintainer'),
            repository="aur",
            aur_votes=aur_data.get('NumVotes', 0),
            aur_popularity=aur_data.get('Popularity', 0.0),
            last_modified=aur_data.get('LastModified'),
            out_of_date=aur_data.get('OutOfDate') is not None
        )
        
        # Parse dependencies
        if 'Depends' in aur_data and aur_data['Depends']:
            metadata.depends = aur_data['Depends']
        
        if 'MakeDepends' in aur_data and aur_data['MakeDepends']:
            metadata.makedepends = aur_data['MakeDepends']
        
        if 'OptDepends' in aur_data and aur_data['OptDepends']:
            metadata.optdepends = aur_data['OptDepends']
        
        if 'Conflicts' in aur_data and aur_data['Conflicts']:
            metadata.conflicts = aur_data['Conflicts']
        
        if 'License' in aur_data and aur_data['License']:
            metadata.licenses = aur_data['License']
        
        if 'Keywords' in aur_data and aur_data['Keywords']:
            metadata.keywords = aur_data['Keywords']
        
        return metadata

    async def _enhance_with_aur_data(self, metadata: PackageMetadata):
        """Enhance package metadata with additional AUR information"""
        # Get more detailed AUR information if needed
        pass

    async def _calculate_intelligence_scores(self, metadata: PackageMetadata):
        """Calculate various intelligence scores for the package"""
        
        # Recommendation score based on multiple factors
        rec_score = 50.0  # Base score
        
        # AUR popularity boost
        if metadata.aur_popularity:
            rec_score += min(30.0, metadata.aur_popularity * 100)
        
        # Vote boost
        if metadata.aur_votes:
            rec_score += min(20.0, metadata.aur_votes / 10)
        
        # Repository preference (official repos preferred)
        if metadata.repository in ['core', 'extra', 'community']:
            rec_score += 20.0
        elif metadata.repository == 'aur':
            rec_score -= 10.0
        
        # Penalize out-of-date packages
        if metadata.out_of_date:
            rec_score -= 30.0
        
        # License preference
        if 'GPL' in ' '.join(metadata.licenses):
            rec_score += 5.0
        elif 'MIT' in ' '.join(metadata.licenses):
            rec_score += 3.0
        
        metadata.recommendation_score = max(0.0, min(100.0, rec_score))
        
        # Stability score
        stability_score = 70.0
        if metadata.repository in ['core', 'extra']:
            stability_score += 20.0
        if not metadata.out_of_date:
            stability_score += 10.0
        
        metadata.stability_score = max(0.0, min(100.0, stability_score))
        
        # Security score (simplified)
        security_score = 60.0
        if metadata.repository in ['core', 'extra']:
            security_score += 25.0
        elif metadata.maintainer:
            security_score += 10.0
        
        metadata.security_score = max(0.0, min(100.0, security_score))
        
        # Maintenance score
        maintenance_score = 50.0
        if metadata.maintainer:
            maintenance_score += 30.0
        if metadata.aur_votes and metadata.aur_votes > 10:
            maintenance_score += 20.0
        
        metadata.maintenance_score = max(0.0, min(100.0, maintenance_score))

    def _parse_size(self, size_str: str) -> Optional[int]:
        """Parse size string to bytes"""
        try:
            size_str = size_str.strip()
            if 'KiB' in size_str:
                return int(float(size_str.replace('KiB', '').strip()) * 1024)
            elif 'MiB' in size_str:
                return int(float(size_str.replace('MiB', '').strip()) * 1024 * 1024)
            elif 'GiB' in size_str:
                return int(float(size_str.replace('GiB', '').strip()) * 1024 * 1024 * 1024)
            else:
                return int(size_str.replace('B', '').replace(' ', ''))
        except Exception:
            return None

    async def analyze_conflicts(self, package_list: List[str]) -> Dict[str, List[str]]:
        """Detect potential conflicts between selected packages"""
        conflicts = {}
        
        # Analyze each package for conflicts
        for package in package_list:
            metadata = await self.analyze_package(package)
            if metadata and metadata.conflicts:
                # Check if any conflicting packages are in the selection
                conflicting = [pkg for pkg in metadata.conflicts if pkg in package_list]
                if conflicting:
                    conflicts[package] = conflicting
        
        return conflicts

    async def resolve_dependencies(self, package_list: List[str]) -> Tuple[List[str], Dict[str, List[str]]]:
        """Resolve dependencies and return full package list with dependency tree"""
        resolved_packages = set(package_list)
        dependency_tree = {}
        
        # BFS dependency resolution
        queue = list(package_list)
        while queue:
            current_package = queue.pop(0)
            
            if current_package in dependency_tree:
                continue
            
            metadata = await self.analyze_package(current_package)
            if metadata and metadata.depends:
                # Clean dependency names (remove version constraints)
                clean_deps = []
                for dep in metadata.depends:
                    clean_dep = re.split('[<>=]', dep)[0].strip()
                    clean_deps.append(clean_dep)
                    
                    if clean_dep not in resolved_packages:
                        resolved_packages.add(clean_dep)
                        queue.append(clean_dep)
                
                dependency_tree[current_package] = clean_deps
            else:
                dependency_tree[current_package] = []
        
        return list(resolved_packages), dependency_tree

    async def get_installation_order(self, package_list: List[str]) -> List[str]:
        """Calculate optimal installation order based on dependencies"""
        _, dependency_tree = await self.resolve_dependencies(package_list)
        
        # Topological sort for dependency order
        installed = set()
        ordered = []
        
        def can_install(package):
            return all(dep in installed for dep in dependency_tree.get(package, []))
        
        while len(ordered) < len(package_list):
            installable = [pkg for pkg in package_list if pkg not in installed and can_install(pkg)]
            
            if not installable:
                # Circular dependency or missing dependency
                remaining = [pkg for pkg in package_list if pkg not in installed]
                ordered.extend(remaining)
                break
            
            # Sort by dependency count (fewest dependencies first)
            installable.sort(key=lambda pkg: len(dependency_tree.get(pkg, [])))
            
            next_package = installable[0]
            ordered.append(next_package)
            installed.add(next_package)
        
        return ordered

    async def estimate_installation_time(self, package_list: List[str]) -> Dict[str, float]:
        """Estimate installation time for packages"""
        estimates = {}
        
        for package in package_list:
            metadata = await self.analyze_package(package)
            if metadata:
                # Base time estimation
                base_time = 10  # 10 seconds base
                
                # Size-based estimation
                if metadata.download_size:
                    download_time = metadata.download_size / (1024 * 1024 * 2)  # 2MB/s assumption
                    base_time += download_time
                
                if metadata.installed_size:
                    install_time = metadata.installed_size / (1024 * 1024 * 10)  # 10MB/s disk speed
                    base_time += install_time
                
                # Repository-based multiplier
                if metadata.repository == 'aur':
                    base_time *= 3  # AUR packages take longer (compilation)
                
                estimates[package] = max(5.0, base_time)  # Minimum 5 seconds
            else:
                estimates[package] = 30.0  # Default estimate
        
        return estimates

    async def get_package_recommendations(self, 
                                       system_info: Dict[str, Any], 
                                       selected_packages: Set[str]) -> List[Tuple[str, float, str]]:
        """Get intelligent package recommendations based on system and selection"""
        recommendations = []
        
        # Analyze system for missing complementary packages
        complement_map = {
            'hyprland': ['waybar', 'dunst', 'rofi'],
            'steam': ['gamemode', 'mangohud'],
            'obs-studio': ['v4l2loopback-dkms'],
            'docker': ['docker-compose'],
            'neovim': ['ripgrep', 'fd'],
        }
        
        for selected_pkg in selected_packages:
            if selected_pkg in complement_map:
                for complement in complement_map[selected_pkg]:
                    if complement not in selected_packages:
                        metadata = await self.analyze_package(complement)
                        if metadata:
                            score = metadata.recommendation_score + 10.0  # Bonus for complementary
                            reason = f"Complements {selected_pkg}"
                            recommendations.append((complement, score, reason))
        
        # System-specific recommendations
        if system_info.get('gpu_vendor') == 'AMD':
            amd_packages = ['corectrl', 'radeontop']
            for pkg in amd_packages:
                if pkg not in selected_packages:
                    metadata = await self.analyze_package(pkg)
                    if metadata:
                        score = metadata.recommendation_score + 15.0  # AMD-specific bonus
                        reason = "Optimized for AMD GPU"
                        recommendations.append((pkg, score, reason))
        
        # Sort by score
        recommendations.sort(key=lambda x: x[1], reverse=True)
        
        return recommendations[:10]  # Top 10 recommendations

    async def cleanup(self):
        """Cleanup resources"""
        if self.aur_session:
            await self.aur_session.close()
        
        # Save cache before exit
        await self._save_cache()

# Example usage and testing
async def main():
    """Test the package intelligence system"""
    import tempfile
    
    cache_dir = Path(tempfile.mkdtemp())
    intelligence = PackageIntelligence(cache_dir)
    
    try:
        await intelligence.initialize()
        
        # Test package analysis
        test_packages = ['hyprland', 'neovim', 'firefox', 'cursor-bin']
        
        for package in test_packages:
            print(f"\n=== Analyzing {package} ===")
            metadata = await intelligence.analyze_package(package)
            if metadata:
                print(f"Description: {metadata.description}")
                print(f"Repository: {metadata.repository}")
                print(f"Size: {metadata.installed_size / (1024*1024) if metadata.installed_size else 'Unknown':.1f} MB")
                print(f"Recommendation Score: {metadata.recommendation_score:.1f}")
                print(f"Dependencies: {len(metadata.depends)}")
                if metadata.aur_votes:
                    print(f"AUR Votes: {metadata.aur_votes}")
        
        # Test conflict detection
        print(f"\n=== Conflict Analysis ===")
        conflicts = await intelligence.analyze_conflicts(test_packages)
        if conflicts:
            for pkg, conflicting in conflicts.items():
                print(f"{pkg} conflicts with: {', '.join(conflicting)}")
        else:
            print("No conflicts detected")
        
        # Test dependency resolution
        print(f"\n=== Dependency Resolution ===")
        resolved, dep_tree = await intelligence.resolve_dependencies(['hyprland'])
        print(f"Resolved packages: {resolved}")
        
    finally:
        await intelligence.cleanup()

if __name__ == "__main__":
    asyncio.run(main())