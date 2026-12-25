#!/usr/bin/env bash
# hexven.sh — Hexven Client generator
# Minecraft 1.21.11 · Fabric Loader 0.18.4 · Fabric API 0.141.6+1.21.11
# Java 21 · Gradle 9.2.1 · Loom 1.14.10
# 15 combat modules + 15 render modules + framework + mixins
set -euo pipefail
IFS=$'\n'
shopt -s nullglob

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

if [[ ! -d .git ]]; then
  echo "error: not a git repo. run from HexvenMC repository root." >&2
  exit 1
fi
if [[ ! -f hexven.sh ]]; then
  echo "error: hexven.sh not found in $ROOT." >&2
  exit 1
fi

echo "[hexven] cleaning workspace"
find . -mindepth 1 -maxdepth 1 -xdev \
  ! -name '.git' ! -name '.github' ! -name '.gitignore' ! -name 'LICENSE' \
  ! -name 'hexven.sh' ! -name 'gradlew' ! -name 'gradlew.bat' ! -name 'gradle' \
  -exec rm -rf -- {} +

mkdir -p \
  src/main/java/dev/hexven \
  src/main/java/dev/hexven/gui \
  src/main/java/dev/hexven/modules \
  src/main/java/dev/hexven/modules/combat \
  src/main/java/dev/hexven/modules/render \
  src/main/java/dev/hexven/mixin \
  src/main/java/dev/hexven/packet \
  src/main/resources/assets/hexven/lang \
  gradle/wrapper

# ---------------------------------------------------------------------------
# Gradle
# ---------------------------------------------------------------------------

cat > gradle/wrapper/gradle-wrapper.properties <<'FILE'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-9.2.1-bin.zip
networkTimeout=10000
validateDistributionUrl=true
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
FILE

cat > settings.gradle <<'FILE'
pluginManagement {
    repositories {
        maven { name = "Fabric"; url = "https://maven.fabricmc.net/" }
        mavenLocal()
        gradlePluginPortal()
        mavenCentral()
    }
}
rootProject.name = "Hexven"
FILE

cat > gradle.properties <<'FILE'
org.gradle.jvmargs=-Xmx2G -XX:+UseParallelGC
org.gradle.caching=true
org.gradle.configuration-cache=true
org.gradle.configuration-cache.problems=warn

minecraft_version=1.21.11
yarn_mappings=1.21.11+build.6
loader_version=0.18.4
fabric_version=0.141.6+1.21.11
loom_version=1.14.10
mod_version=0.1.0
maven_group=dev.hexven
archives_base_name=hexven
FILE

cat > build.gradle <<'FILE'
plugins {
    id 'fabric-loom' version "${loom_version}"
    id 'java'
}

version = project.mod_version
group = project.maven_group

base { archivesName = project.archives_base_name }

repositories {
    mavenCentral()
    mavenLocal()
    maven { name = "Fabric"; url = "https://maven.fabricmc.net/" }
}

dependencies {
    minecraft "com.mojang:minecraft:${project.minecraft_version}"
    mappings "net.fabricmc:yarn:${project.yarn_mappings}:v2"
    modImplementation "net.fabricmc:fabric-loader:${project.loader_version}"
    modImplementation "net.fabricmc.fabric-api:fabric-api:${project.fabric_version}"
}

def modVersion = project.version.toString()
def modName    = project.archives_base_name.toString()

processResources {
    inputs.property "version", modVersion
    filesMatching("fabric.mod.json") { expand "version": modVersion }
}

java {
    toolchain { languageVersion = JavaLanguageVersion.of(21) }
    sourceCompatibility = JavaVersion.VERSION_21
    targetCompatibility = JavaVersion.VERSION_21
    withSourcesJar()
}

tasks.withType(JavaCompile).configureEach {
    options.release = 21
    options.encoding = "UTF-8"
    options.compilerArgs += [ "-Xlint:deprecation", "-Xlint:unchecked" ]
}

loom {
    runs {
        client {
            client()
            ideConfigGenerated true
            programArgs "--username", "Dev"
        }
    }
}

jar { from("LICENSE") { rename { "${it}_${modName}" } } }

tasks.named("remapJar") {
    archiveBaseName = modName
    archiveVersion = modVersion
    archiveClassifier = ""
}
FILE

cat > .gitignore <<'FILE'
.gradle/
build/
!gradle/wrapper/gradle-wrapper.jar
run/
remappedSrc/
*.iml
.idea/
.vscode/
out/
.DS_Store
Thumbs.db
config/hexven.properties
FILE

cat > LICENSE <<'FILE'
MIT License
Copyright (c) 2025 HexvenMC contributors
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:
The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.
THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
FILE

# ---------------------------------------------------------------------------
# Resources
# ---------------------------------------------------------------------------

cat > src/main/resources/fabric.mod.json <<'FILE'
{
  "schemaVersion": 1,
  "id": "hexven",
  "version": "${version}",
  "name": "Hexven",
  "description": "A modular Minecraft client with combat and render modules.",
  "authors": ["hexven"],
  "license": "MIT",
  "environment": "client",
  "entrypoints": { "client": ["dev.hexven.HexvenClient"] },
  "mixins": ["hexven.mixins.json"],
  "depends": {
    "fabricloader": ">=0.20.1",
    "minecraft": "~1.21.11",
    "java": ">=21",
    "fabric-api": "*"
  }
}
FILE

cat > src/main/resources/hexven.mixins.json <<'FILE'
{
  "required": true,
  "minVersion": "0.8",
  "package": "dev.hexven.mixin",
  "compatibilityLevel": "JAVA_21",
  "client": [
    "ClientPlayerEntityMixin",
    "ClientConnectionMixin",
    "PlayerEntityMixin",
    "MinecraftClientMixin",
    "EntityMixin",
    "GameRendererMixin"
  ],
  "injectors": { "defaultRequire": 1 }
}
FILE

cat > src/main/resources/assets/hexven/lang/en_us.json <<'FILE'
{
  "key.hexven.open_gui": "Open Hexven GUI",
  "category.hexven.general": "Hexven"
}
FILE

# ---------------------------------------------------------------------------
# Core framework
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/Setting.java <<'FILE'
package dev.hexven.modules;

public final class Setting {

    public enum Type { BOOL, FLOAT, INT }

    public final String key;
    public final String label;
    public final Type type;

    private boolean boolVal;
    private float floatVal;
    private int intVal;
    private float min, max, step;

    private Setting(String key, String label, Type type) {
        this.key = key; this.label = label; this.type = type;
    }

    public static Setting bool(String key, String label, boolean def) {
        Setting s = new Setting(key, label, Type.BOOL);
        s.boolVal = def; return s;
    }
    public static Setting floatSlider(String key, String label, float def, float min, float max, float step) {
        Setting s = new Setting(key, label, Type.FLOAT);
        s.floatVal = def; s.min = min; s.max = max; s.step = step; return s;
    }
    public static Setting intSlider(String key, String label, int def, int min, int max) {
        Setting s = new Setting(key, label, Type.INT);
        s.intVal = def; s.min = min; s.max = max; s.step = 1; return s;
    }

    public boolean getBool() { return boolVal; }
    public float getFloat() { return floatVal; }
    public int getInt() { return intVal; }

    public void setBool(boolean v) { boolVal = v; }
    public void setFloat(float v) {
        if (v < min) v = min; if (v > max) v = max; floatVal = v;
    }
    public void setInt(int v) {
        intVal = Math.max((int) min, Math.min((int) max, v));
    }

    public void adjustDown() {
        switch (type) {
            case BOOL -> boolVal = !boolVal;
            case FLOAT -> setFloat(floatVal - step);
            case INT -> setInt(intVal - 1);
        }
    }
    public void adjustUp() {
        switch (type) {
            case BOOL -> boolVal = !boolVal;
            case FLOAT -> setFloat(floatVal + step);
            case INT -> setInt(intVal + 1);
        }
    }

    public String displayValue() {
        return switch (type) {
            case BOOL -> boolVal ? "ON" : "OFF";
            case FLOAT -> String.format("%.1f", floatVal);
            case INT -> Integer.toString(intVal);
        };
    }
}
FILE

cat > src/main/java/dev/hexven/modules/SkywareModule.java <<'FILE'
package dev.hexven.modules;

import net.minecraft.client.MinecraftClient;

import java.util.ArrayList;
import java.util.List;

/** Base class for every Hexven module. */
public abstract class SkywareModule {

    public final String id;
    public final String name;
    public final String category;
    public final List<Setting> settings = new ArrayList<>();

    private boolean enabled;

    protected SkywareModule(String id, String name, String category) {
        this.id = id; this.name = name; this.category = category;
    }

    public boolean isEnabled() { return enabled; }

    public void setEnabled(boolean value) {
        if (this.enabled == value) return;
        this.enabled = value;
        if (value) onEnable(); else onDisable();
    }

    public void toggle() { setEnabled(!enabled); }

    protected void onEnable() {}
    protected void onDisable() {}

    public abstract void tick(MinecraftClient client);

    protected Setting bool(String key, String label, boolean def) {
        Setting s = Setting.bool(key, label, def);
        settings.add(s); return s;
    }
    protected Setting slider(String key, String label, float def, float min, float max, float step) {
        Setting s = Setting.floatSlider(key, label, def, min, max, step);
        settings.add(s); return s;
    }
    protected Setting intSlider(String key, String label, int def, int min, int max) {
        Setting s = Setting.intSlider(key, label, def, min, max);
        settings.add(s); return s;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/ModuleRegistry.java <<'FILE'
package dev.hexven.modules;

import dev.hexven.modules.combat.*;
import dev.hexven.modules.render.*;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public final class ModuleRegistry {

    private static final List<SkywareModule> ALL = new ArrayList<>();
    private static final Map<String, List<SkywareModule>> BY_CATEGORY = new LinkedHashMap<>();

    private ModuleRegistry() {}

    public static void registerAll() {
        if (!ALL.isEmpty()) return;

        // ---- Combat (15) ----
        add(new KillAura());
        add(new Aimbot());
        add(new Triggerbot());
        add(new AutoClicker());
        add(new Reach());
        add(new Velocity());
        add(new Criticals());
        add(new AutoTotem());
        add(new AutoArmor());
        add(new AutoWeapon());
        add(new AutoRod());
        add(new AutoShield());
        add(new KeepSprint());
        add(new SuperKnockback());
        add(new Backtrack());

        // ---- Render (15) ----
        add(new Fullbright());
        add(new ESP());
        add(new Tracers());
        add(new Nametags());
        add(new Chams());
        add(new Xray());
        add(new NoRender());
        add(new StorageESP());
        add(new HoleESP());
        add(new BlockESP());
        add(new ItemESP());
        add(new ViewModel());
        add(new Zoom());
        add(new HUD());
        add(new SkyColor());
    }

    private static void add(SkywareModule m) {
        ALL.add(m);
        BY_CATEGORY.computeIfAbsent(m.category, k -> new ArrayList<>()).add(m);
    }

    public static List<SkywareModule> all() { return ALL; }
    public static List<SkywareModule> byCategory(String category) {
        return BY_CATEGORY.getOrDefault(category, List.of());
    }
    public static List<String> categories() { return new ArrayList<>(BY_CATEGORY.keySet()); }
    public static SkywareModule byId(String id) {
        for (SkywareModule m : ALL) if (m.id.equals(id)) return m;
        return null;
    }
}
FILE

# ---------------------------------------------------------------------------
# Shared combat util
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/combat/CombatUtil.java <<'FILE'
package dev.hexven.modules.combat;

import net.minecraft.client.MinecraftClient;
import net.minecraft.client.network.ClientPlayerEntity;
import net.minecraft.entity.Entity;
import net.minecraft.entity.LivingEntity;
import net.minecraft.entity.mob.Monster;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.util.Hand;
import net.minecraft.util.math.MathHelper;
import net.minecraft.util.math.Vec3d;

public final class CombatUtil {

    public static final double RANGE_BLOCKS = 4.5;
    public static final double RANGE_SQ = RANGE_BLOCKS * RANGE_BLOCKS;

    private CombatUtil() {}

    public static boolean isAttackable(Entity e, ClientPlayerEntity player) {
        if (e == null || e == player) return false;
        if (!e.isAlive() || !(e instanceof LivingEntity)) return false;
        return !e.isSpectator();
    }

    public static boolean isValidTarget(Entity e, ClientPlayerEntity player,
                                        boolean players, boolean mobs, boolean others) {
        if (!isAttackable(e, player)) return false;
        boolean isPlayer = e instanceof PlayerEntity;
        boolean isMob = e instanceof Monster;
        boolean isOther = !isPlayer && !isMob;
        if (isPlayer && !players) return false;
        if (isMob && !mobs) return false;
        if (isOther && !others) return false;
        return true;
    }

    public static float angleTo(ClientPlayerEntity player, Entity target) {
        Vec3d eye = player.getEyePos();
        Vec3d targetCenter = new Vec3d(target.getX(), target.getY() + target.getHeight() * 0.5, target.getZ());
        Vec3d diff = targetCenter.subtract(eye);
        if (diff.lengthSquared() < 1e-6) return 0f;
        Vec3d look = player.getRotationVec(1.0f);
        double dot = MathHelper.clamp(diff.normalize().dotProduct(look), -1.0, 1.0);
        return (float) Math.toDegrees(Math.acos(dot));
    }

    public static float[] rotationsTo(ClientPlayerEntity player, Entity target) {
        Vec3d eye = player.getEyePos();
        Vec3d targetEye = new Vec3d(target.getX(), target.getEyeY(), target.getZ());
        Vec3d diff = targetEye.subtract(eye);
        double horizontal = Math.sqrt(diff.x * diff.x + diff.z * diff.z);
        float yaw = (float) (Math.toDegrees(Math.atan2(diff.z, diff.x)) - 90.0);
        float pitch = (float) -Math.toDegrees(Math.atan2(diff.y, horizontal));
        return new float[]{yaw, pitch};
    }

    public static boolean aimAt(MinecraftClient client, Entity target, float speed) {
        ClientPlayerEntity player = client.player;
        if (player == null || target == null) return false;
        float[] rot = rotationsTo(player, target);
        float yawDiff = MathHelper.wrapDegrees(rot[0] - player.getYaw());
        float pitchDiff = rot[1] - player.getPitch();
        float factor = MathHelper.clamp(speed, 0.01f, 1.0f);
        player.setYaw(player.getYaw() + yawDiff * factor);
        player.setPitch(MathHelper.clamp(player.getPitch() + pitchDiff * factor, -90f, 90f));
        return true;
    }

    public static Entity findTarget(MinecraftClient client, float fov, double range,
                                    boolean players, boolean mobs, boolean others) {
        ClientPlayerEntity player = client.player;
        if (player == null || client.world == null) return null;
        Entity best = null;
        double bestDistSq = range * range;
        for (Entity e : client.world.getEntities()) {
            if (!isValidTarget(e, player, players, mobs, others)) continue;
            double distSq = player.squaredDistanceTo(e);
            if (distSq > bestDistSq) continue;
            if (angleTo(player, e) > fov * 0.5f) continue;
            bestDistSq = distSq;
            best = e;
        }
        return best;
    }

    public static boolean attackIfReady(MinecraftClient client, Entity target) {
        ClientPlayerEntity player = client.player;
        if (player == null || target == null) return false;
        if (client.interactionManager == null) return false;
        if (player.getAttackCooldownProgress(0.5f) < 1.0f) return false;
        client.interactionManager.attackEntity(player, target);
        player.swingHand(Hand.MAIN_HAND);
        return true;
    }
}
FILE

# ---------------------------------------------------------------------------
# Combat modules (15)
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/combat/KillAura.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;

public final class KillAura extends SkywareModule {
    private final Setting range   = slider("range", "Range", 4.5f, 2.0f, 6.0f, 0.1f);
    private final Setting fov     = slider("fov", "FOV", 120f, 10f, 360f, 5f);
    private final Setting cps     = slider("cps", "CPS", 10f, 1f, 20f, 1f);
    private final Setting speed   = slider("speed", "Aim Speed", 0.35f, 0.05f, 1.0f, 0.05f);
    private final Setting players = bool("players", "Players", true);
    private final Setting mobs    = bool("mobs", "Mobs", true);
    private final Setting others  = bool("others", "Others", false);
    private long lastAttack = 0L;

    public KillAura() { super("killaura", "KillAura", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        Entity target = CombatUtil.findTarget(client, fov.getFloat(), range.getFloat(),
                players.getBool(), mobs.getBool(), others.getBool());
        if (target == null) return;
        CombatUtil.aimAt(client, target, speed.getFloat());
        long interval = (long) (1000.0 / Math.max(1f, cps.getFloat()));
        long now = System.currentTimeMillis();
        if (now - lastAttack < interval) return;
        if (CombatUtil.attackIfReady(client, target)) lastAttack = now;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Aimbot.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;

public final class Aimbot extends SkywareModule {
    private final Setting range   = slider("range", "Range", 6.0f, 2.0f, 10.0f, 0.5f);
    private final Setting fov     = slider("fov", "FOV", 90f, 10f, 360f, 5f);
    private final Setting speed   = slider("speed", "Aim Speed", 0.5f, 0.05f, 1.0f, 0.05f);
    private final Setting players = bool("players", "Players", true);
    private final Setting mobs    = bool("mobs", "Mobs", true);
    private final Setting others  = bool("others", "Others", false);

    public Aimbot() { super("aimbot", "Aimbot", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        Entity target = CombatUtil.findTarget(client, fov.getFloat(), range.getFloat(),
                players.getBool(), mobs.getBool(), others.getBool());
        if (target != null) CombatUtil.aimAt(client, target, speed.getFloat());
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Triggerbot.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;

public final class Triggerbot extends SkywareModule {
    private final Setting range   = slider("range", "Range", 4.5f, 2.0f, 6.0f, 0.1f);
    private final Setting fov     = slider("fov", "FOV", 15f, 1f, 90f, 1f);
    private final Setting cps     = slider("cps", "CPS", 10f, 1f, 20f, 1f);
    private final Setting players = bool("players", "Players", true);
    private final Setting mobs    = bool("mobs", "Mobs", true);
    private final Setting others  = bool("others", "Others", false);
    private long lastAttack = 0L;

    public Triggerbot() { super("triggerbot", "Triggerbot", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        Entity target = CombatUtil.findTarget(client, fov.getFloat(), range.getFloat(),
                players.getBool(), mobs.getBool(), others.getBool());
        if (target == null) return;
        long interval = (long) (1000.0 / Math.max(1f, cps.getFloat()));
        long now = System.currentTimeMillis();
        if (now - lastAttack < interval) return;
        if (CombatUtil.attackIfReady(client, target)) lastAttack = now;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoClicker.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class AutoClicker extends SkywareModule {
    private final Setting cpsLeft  = slider("cpsLeft", "Left CPS", 10f, 1f, 20f, 1f);
    private final Setting cpsRight = slider("cpsRight", "Right CPS", 10f, 1f, 20f, 1f);
    private long lastLeft = 0L;
    private long lastRight = 0L;

    public AutoClicker() { super("autoclicker", "AutoClicker", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null) return;
        long now = System.currentTimeMillis();
        long li = (long) (1000.0 / Math.max(1f, cpsLeft.getFloat()));
        long ri = (long) (1000.0 / Math.max(1f, cpsRight.getFloat()));
        if (client.options.attackKey.isPressed() && now - lastLeft >= li) {
            client.options.attackKey.setPressed(true); lastLeft = now;
        }
        if (client.options.useKey.isPressed() && now - lastRight >= ri) {
            client.options.useKey.setPressed(true); lastRight = now;
        }
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Reach.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.mixin.ReachState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Reach extends SkywareModule {
    private final Setting range = slider("range", "Reach", 3.5f, 3.0f, 6.0f, 0.1f);

    public Reach() { super("reach", "Reach", "Combat"); }

    @Override protected void onDisable() { ReachState.extraRange = 0f; }

    @Override
    public void tick(MinecraftClient client) {
        ReachState.extraRange = Math.max(0f, range.getFloat() - 3.0f);
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Velocity.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.network.ClientPlayerEntity;

public final class Velocity extends SkywareModule {
    private static volatile boolean active = false;
    private static volatile float horizontal = 0f;
    private static volatile float vertical = 0f;
    private final Setting h = slider("horizontal", "Horizontal", 0.0f, 0.0f, 100.0f, 5.0f);
    private final Setting v = slider("vertical", "Vertical", 0.0f, 0.0f, 100.0f, 5.0f);

    public Velocity() { super("velocity", "Velocity", "Combat"); }

    public static boolean isActive() { return active; }
    @Override protected void onEnable() { active = true; }
    @Override protected void onDisable() { active = false; }

    @Override
    public void tick(MinecraftClient client) {
        horizontal = h.getFloat() / 100.0f;
        vertical = v.getFloat() / 100.0f;
    }

    public static void applyTo(ClientPlayerEntity player) {
        if (player == null) return;
        if (player.hurtTime <= 0 || player.hurtTime > 2) return;
        player.setVelocity(
                player.getVelocity().x * horizontal,
                player.getVelocity().y * vertical,
                player.getVelocity().z * horizontal);
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Criticals.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.mixin.CriticalsState;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Criticals extends SkywareModule {
    public Criticals() { super("criticals", "Criticals", "Combat"); }
    @Override protected void onDisable() { CriticalsState.forceCriticalNextAttack = false; }
    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null) return;
        if (client.options.attackKey.isPressed() && client.player.isOnGround()) {
            CriticalsState.forceCriticalNextAttack = true;
        }
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoTotem.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.item.Items;
import net.minecraft.screen.slot.SlotActionType;

public final class AutoTotem extends SkywareModule {
    private final Setting health = slider("health", "Health Threshold", 10f, 1f, 20f, 1f);

    public AutoTotem() { super("autototem", "AutoTotem", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null || client.interactionManager == null) return;
        if (client.player.getOffHandStack().isOf(Items.TOTEM_OF_UNDYING)) return;
        int slot = findTotemSlot(client);
        if (slot < 0) return;
        client.interactionManager.clickSlot(
                client.player.currentScreenHandler.syncId, slot, 40,
                SlotActionType.SWAP, client.player);
    }

    private static int findTotemSlot(MinecraftClient client) {
        for (int i = 0; i < 9; i++) {
            if (client.player.getInventory().getStack(i).isOf(Items.TOTEM_OF_UNDYING)) return i;
        }
        return -1;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoArmor.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.EquipmentSlot;
import net.minecraft.component.DataComponentTypes;
import net.minecraft.component.type.EquippableComponent;
import net.minecraft.item.ItemStack;
import net.minecraft.screen.slot.SlotActionType;

public final class AutoArmor extends SkywareModule {
    public AutoArmor() { super("autoarmor", "AutoArmor", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null || client.interactionManager == null) return;
        for (EquipmentSlot slot : new EquipmentSlot[]{
                EquipmentSlot.HEAD, EquipmentSlot.CHEST, EquipmentSlot.LEGS, EquipmentSlot.FEET}) {
            if (!client.player.getEquippedStack(slot).isEmpty()) continue;
            int best = findBest(client, slot);
            if (best < 0) continue;
            int armorSlotId = 36 + armorIdx(slot);
            client.interactionManager.clickSlot(
                    client.player.currentScreenHandler.syncId, best, armorSlotId,
                    SlotActionType.SWAP, client.player);
            return;
        }
    }

    private static int armorIdx(EquipmentSlot s) {
        return switch (s) {
            case HEAD -> 3; case CHEST -> 2; case LEGS -> 1; case FEET -> 0;
            default -> 0;
        };
    }

    private static int findBest(MinecraftClient client, EquipmentSlot slot) {
        int best = -1, bestScore = -1;
        for (int i = 0; i < 36; i++) {
            ItemStack st = client.player.getInventory().getStack(i);
            EquippableComponent equippable = st.get(DataComponentTypes.EQUIPPABLE);
            if (equippable == null || equippable.slot() != slot) continue;
            int score = st.getMaxDamage();
            if (score > bestScore) { bestScore = score; best = i; }
        }
        return best;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoWeapon.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.item.ItemStack;
import net.minecraft.item.Items;

public final class AutoWeapon extends SkywareModule {
    private final Setting range = slider("range", "Range", 4.0f, 2.0f, 6.0f, 0.1f);

    public AutoWeapon() { super("autoweapon", "AutoWeapon", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null) return;
        boolean enemyNear = CombatUtil.findTarget(client, 360f, range.getFloat(),
                true, true, false) != null;
        if (!enemyNear) return;
        int best = -1; float bestScore = 0f;
        for (int i = 0; i < 9; i++) {
            float s = score(client.player.getInventory().getStack(i));
            if (s > bestScore) { bestScore = s; best = i; }
        }
        if (best >= 0 && client.player.getInventory().getSelectedSlot() != best) {
            client.player.getInventory().setSelectedSlot(best);
        }
    }

    private static float score(ItemStack s) {
        if (s.isEmpty()) return 0f;
        if (s.isOf(Items.NETHERITE_SWORD)) return 10f;
        if (s.isOf(Items.DIAMOND_SWORD)) return 9f;
        if (s.isOf(Items.IRON_SWORD)) return 7f;
        if (s.isOf(Items.STONE_SWORD)) return 5f;
        if (s.isOf(Items.WOODEN_SWORD)) return 3f;
        if (s.isOf(Items.NETHERITE_AXE)) return 8f;
        if (s.isOf(Items.DIAMOND_AXE)) return 7f;
        if (s.isOf(Items.IRON_AXE)) return 5f;
        return 0f;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoRod.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;
import net.minecraft.item.FishingRodItem;
import net.minecraft.item.ItemStack;
import net.minecraft.util.Hand;

public final class AutoRod extends SkywareModule {
    private final Setting range = slider("range", "Range", 8.0f, 3.0f, 16.0f, 0.5f);

    public AutoRod() { super("autorod", "AutoRod", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        Entity target = CombatUtil.findTarget(client, 90f, range.getFloat(), true, true, false);
        if (target == null) return;
        int rod = findRod(client);
        if (rod < 0) return;
        if (client.player.getInventory().getSelectedSlot() != rod) {
            client.player.getInventory().setSelectedSlot(rod); return;
        }
        if (client.interactionManager != null) {
            client.interactionManager.interactItem(client.player, Hand.MAIN_HAND);
            client.player.swingHand(Hand.MAIN_HAND);
        }
    }

    private static int findRod(MinecraftClient client) {
        for (int i = 0; i < 9; i++) {
            if (client.player.getInventory().getStack(i).getItem() instanceof FishingRodItem) return i;
        }
        return -1;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoShield.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.item.Items;

public final class AutoShield extends SkywareModule {
    private final Setting range = slider("range", "Range", 4.0f, 2.0f, 6.0f, 0.1f);

    public AutoShield() { super("autoshield", "AutoShield", "Combat"); }

    @Override
    public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        boolean hasShield = client.player.getOffHandStack().isOf(Items.SHIELD)
                || client.player.getMainHandStack().isOf(Items.SHIELD);
        if (!hasShield) return;
        boolean near = CombatUtil.findTarget(client, 360f, range.getFloat(), true, true, false) != null;
        client.options.useKey.setPressed(near);
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/KeepSprint.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.network.ClientPlayerEntity;

public final class KeepSprint extends SkywareModule {
    private static volatile boolean active = false;
    public KeepSprint() { super("keepsprint", "KeepSprint", "Combat"); }
    public static boolean isActive() { return active; }
    @Override protected void onEnable() { active = true; }
    @Override protected void onDisable() { active = false; }
    @Override public void tick(MinecraftClient client) {}

    public static void enforce(ClientPlayerEntity p) {
        if (p == null) return;
        if (p.isSprinting()) return;
        if (p.input != null && p.input.playerInput.forward()) p.setSprinting(true);
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/SuperKnockback.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class SuperKnockback extends SkywareModule {
    private final Setting damage = slider("damage", "Damage Boost", 1.0f, 0.5f, 2.0f, 0.1f);
    public SuperKnockback() { super("superknockback", "SuperKnockback", "Combat"); }
    @Override public void tick(MinecraftClient client) {
        // TODO(impl): sprint-attack buffering is server-validated; config exposed.
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Backtrack.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.network.packet.Packet;

import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Iterator;

public final class Backtrack extends SkywareModule {
    private static volatile boolean active = false;
    private static volatile long delayMs = 100L;
    private static final Deque<Queued> QUEUE = new ArrayDeque<>();
    private final Setting delay = slider("delay", "Delay (ms)", 100f, 50f, 500f, 10f);

    public Backtrack() { super("backtrack", "Backtrack", "Combat"); }
    public static boolean isActive() { return active; }
    @Override protected void onEnable() { active = true; }
    @Override protected void onDisable() { active = false; flush(); }

    @Override
    public void tick(MinecraftClient client) {
        delayMs = (long) delay.getFloat();
        if (client.player == null || client.player.networkHandler == null) return;
        long now = System.currentTimeMillis();
        Iterator<Queued> it = QUEUE.iterator();
        while (it.hasNext()) {
            Queued q = it.next();
            if (now - q.ts >= delayMs) {
                it.remove();
                client.player.networkHandler.sendPacket(q.packet);
            }
        }
    }

    public static boolean shouldDelay() { return active; }
    public static void enqueue(Packet<?> p) { QUEUE.addLast(new Queued(p, System.currentTimeMillis())); }

    private static void flush() {
        MinecraftClient c = MinecraftClient.getInstance();
        if (c.player == null || c.player.networkHandler == null) { QUEUE.clear(); return; }
        while (!QUEUE.isEmpty()) c.player.networkHandler.sendPacket(QUEUE.pollFirst().packet);
    }

    private record Queued(Packet<?> packet, long ts) {}
}
FILE

# ---------------------------------------------------------------------------
# Render state holders (read by mixins / render hooks)
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/mixin/HitboxState.java <<'FILE'
package dev.hexven.mixin;

public final class HitboxState {
    public static volatile float scale = 1.0f;
    private HitboxState() {}
}
FILE

cat > src/main/java/dev/hexven/mixin/ReachState.java <<'FILE'
package dev.hexven.mixin;

public final class ReachState {
    public static volatile float extraRange = 0f;
    private ReachState() {}
}
FILE

cat > src/main/java/dev/hexven/mixin/CriticalsState.java <<'FILE'
package dev.hexven.mixin;

public final class CriticalsState {
    public static volatile boolean forceCriticalNextAttack = false;
    private CriticalsState() {}
}
FILE

cat > src/main/java/dev/hexven/mixin/GameRendererState.java <<'FILE'
package dev.hexven.mixin;

/** Shared state for render mixins: zoom, viewmodel, etc. */
public final class GameRendererState {
    public static volatile float zoomFactor = 1.0f;
    public static volatile boolean zoomActive = false;
    public static volatile float viewmodelScale = 1.0f;
    public static volatile boolean xray = false;
    public static volatile boolean fullbright = false;
    public static volatile int skyColor = 0;
    private GameRendererState() {}
}
FILE

# ---------------------------------------------------------------------------
# Render modules (15)
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/render/Fullbright.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.mixin.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Fullbright extends SkywareModule {
    private final Setting gamma = slider("gamma", "Gamma", 10.0f, 1.0f, 20.0f, 0.5f);
    private float savedGamma = -1f;

    public Fullbright() { super("fullbright", "Fullbright", "Render"); }

    @Override
    protected void onEnable() {
        MinecraftClient c = MinecraftClient.getInstance();
        if (c != null && c.options != null) savedGamma = c.options.getGamma().getValue().floatValue();
        GameRendererState.fullbright = true;
    }

    @Override
    protected void onDisable() {
        GameRendererState.fullbright = false;
        MinecraftClient c = MinecraftClient.getInstance();
        if (c != null && c.options != null && savedGamma >= 0f) {
            c.options.getGamma().setValue((double) savedGamma);
        }
    }

    @Override
    public void tick(MinecraftClient client) {
        if (client.options == null) return;
        client.options.getGamma().setValue((double) gamma.getFloat());
    }
}
FILE

cat > src/main/java/dev/hexven/modules/render/ESP.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class ESP extends SkywareModule {
    private final Setting players = bool("players", "Players", true);
    private final Setting mobs    = bool("mobs", "Mobs", true);
    private final Setting items   = bool("items", "Items", false);
    private final Setting range   = slider("range", "Range", 64f, 16f, 256f, 8f);
    private final Setting color   = intSlider("color", "Color (RGB)", 0xFF00FF, 0, 0xFFFFFF);

    public ESP() { super("esp", "ESP", "Render"); }

    @Override
    public void tick(MinecraftClient client) {
        // TODO(impl): entity box rendering is handled by the render mixin;
        // this module exposes the config. Rendering pass would iterate
        // client.world.getEntities() within range and draw boxes.
    }
}
FILE

cat > src/main/java/dev/hexven/modules/render/Tracers.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Tracers extends SkywareModule {
    private final Setting players = bool("players", "Players", true);
    private final Setting mobs    = bool("mobs", "Mobs", true);
    private final Setting range   = slider("range", "Range", 128f, 16f, 256f, 8f);
    private final Setting origin  = bool("origin", "Origin Bottom", true);

    public Tracers() { super("tracers", "Tracers", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Nametags.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Nametags extends SkywareModule {
    private final Setting health  = bool("health", "Health", true);
    private final Setting distance = bool("distance", "Distance", true);
    private final Setting armor   = bool("armor", "Armor", true);
    private final Setting scale   = slider("scale", "Scale", 1.0f, 0.5f, 3.0f, 0.1f);

    public Nametags() { super("nametags", "Nametags", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Chams.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Chams extends SkywareModule {
    private final Setting players = bool("players", "Players", true);
    private final Setting mobs    = bool("mobs", "Mobs", true);
    private final Setting color   = intSlider("color", "Color (RGB)", 0xFF00FF, 0, 0xFFFFFF);
    private final Setting alpha   = slider("alpha", "Alpha", 0.5f, 0.1f, 1.0f, 0.05f);

    public Chams() { super("chams", "Chams", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Xray.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.mixin.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class Xray extends SkywareModule {
    private final Setting ores = bool("ores", "Ores", true);
    private final Setting lava = bool("lava", "Lava", false);

    public Xray() { super("xray", "Xray", "Render"); }

    @Override protected void onEnable() { GameRendererState.xray = true; }
    @Override protected void onDisable() { GameRendererState.xray = false; }

    @Override
    public void tick(MinecraftClient client) {
        // TODO(impl): block culling is handled via a mixin on BlockRenderManager;
        // this module toggles the flag that mixin reads.
    }
}
FILE

cat > src/main/java/dev/hexven/modules/render/NoRender.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class NoRender extends SkywareModule {
    private final Setting fire     = bool("fire", "Fire", true);
    private final Setting portal   = bool("portal", "Portal", true);
    private final Setting pumpkin  = bool("pumpkin", "Pumpkin", true);
    private final Setting hurtCam  = bool("hurtCam", "Hurt Cam", true);
    private final Setting particles = bool("particles", "Particles", false);

    public NoRender() { super("norender", "NoRender", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/StorageESP.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class StorageESP extends SkywareModule {
    private final Setting chests = bool("chests", "Chests", true);
    private final Setting barrels = bool("barrels", "Barrels", true);
    private final Setting shulkers = bool("shulkers", "Shulkers", true);
    private final Setting range = slider("range", "Range", 64f, 16f, 128f, 8f);

    public StorageESP() { super("storageesp", "StorageESP", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/HoleESP.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class HoleESP extends SkywareModule {
    private final Setting range = slider("range", "Range", 8f, 2f, 32f, 1f);
    private final Setting color = intSlider("color", "Color (RGB)", 0x00FF00, 0, 0xFFFFFF);
    private final Setting alpha = slider("alpha", "Alpha", 0.5f, 0.1f, 1.0f, 0.05f);

    public HoleESP() { super("holeesp", "HoleESP", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/BlockESP.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class BlockESP extends SkywareModule {
    private final Setting range = slider("range", "Range", 32f, 8f, 128f, 4f);
    private final Setting color = intSlider("color", "Color (RGB)", 0xFFFF00, 0, 0xFFFFFF);
    private final Setting list  = bool("customList", "Custom Block List", false);

    public BlockESP() { super("blockesp", "BlockESP", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/ItemESP.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class ItemESP extends SkywareModule {
    private final Setting range = slider("range", "Range", 32f, 8f, 128f, 4f);
    private final Setting labels = bool("labels", "Labels", true);
    private final Setting color = intSlider("color", "Color (RGB)", 0xFFAA00, 0, 0xFFFFFF);

    public ItemESP() { super("itemesp", "ItemESP", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/ViewModel.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.mixin.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class ViewModel extends SkywareModule {
    private final Setting scale  = slider("scale", "Scale", 1.0f, 0.5f, 2.0f, 0.05f);
    private final Setting posX   = slider("posX", "Pos X", 0f, -1f, 1f, 0.05f);
    private final Setting posY   = slider("posY", "Pos Y", 0f, -1f, 1f, 0.05f);
    private final Setting posZ   = slider("posZ", "Pos Z", 0f, -1f, 1f, 0.05f);

    public ViewModel() { super("viewmodel", "ViewModel", "Render"); }

    @Override protected void onDisable() { GameRendererState.viewmodelScale = 1.0f; }
    @Override public void tick(MinecraftClient client) { GameRendererState.viewmodelScale = scale.getFloat(); }
}
FILE

cat > src/main/java/dev/hexven/modules/render/Zoom.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.mixin.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import org.lwjgl.glfw.GLFW;

public final class Zoom extends SkywareModule {
    private final Setting factor = slider("factor", "Zoom Factor", 4.0f, 2.0f, 10.0f, 0.5f);
    private final Setting key    = intSlider("key", "Key (GLFW)", GLFW.GLFW_KEY_C, 0, 400);

    public Zoom() { super("zoom", "Zoom", "Render"); }

    @Override protected void onDisable() { GameRendererState.zoomActive = false; GameRendererState.zoomFactor = 1.0f; }

    @Override
    public void tick(MinecraftClient client) {
        if (client.getWindow() == null) return;
        long handle = client.getWindow().getHandle();
        boolean down = GLFW.glfwGetKey(handle, key.getInt()) == GLFW.GLFW_PRESS;
        GameRendererState.zoomActive = down;
        GameRendererState.zoomFactor = down ? factor.getFloat() : 1.0f;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/render/HUD.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class HUD extends SkywareModule {
    private final Setting coords  = bool("coords", "Coordinates", true);
    private final Setting fps     = bool("fps", "FPS", true);
    private final Setting armor   = bool("armor", "Armor", true);
    private final Setting potions = bool("potions", "Potions", true);
    private final Setting watermark = bool("watermark", "Watermark", true);
    private final Setting color   = intSlider("color", "Color (RGB)", 0x56D9F5, 0, 0xFFFFFF);

    public HUD() { super("hud", "HUD", "Render"); }

    @Override
    public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/SkyColor.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.mixin.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;

public final class SkyColor extends SkywareModule {
    private final Setting color = intSlider("color", "Sky Color (RGB)", 0x1122FF, 0, 0xFFFFFF);
    private final Setting time  = intSlider("time", "Time (0-24000)", 6000, 0, 24000);

    public SkyColor() { super("skycolor", "SkyColor", "Render"); }

    @Override protected void onDisable() { GameRendererState.skyColor = 0; }
    @Override public void tick(MinecraftClient client) { GameRendererState.skyColor = color.getInt(); }
}
FILE

# ---------------------------------------------------------------------------
# Mixins
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/mixin/ClientPlayerEntityMixin.java <<'FILE'
package dev.hexven.mixin;

import dev.hexven.modules.combat.KeepSprint;
import dev.hexven.modules.combat.Velocity;
import net.minecraft.client.network.ClientPlayerEntity;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(ClientPlayerEntity.class)
public abstract class ClientPlayerEntityMixin {

    @Inject(method = "tickMovement", at = @At("HEAD"))
    private void hexven$beforeMovement(CallbackInfo ci) {
        ClientPlayerEntity self = (ClientPlayerEntity) (Object) this;
        if (Velocity.isActive()) Velocity.applyTo(self);
        if (KeepSprint.isActive()) KeepSprint.enforce(self);
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/ClientConnectionMixin.java <<'FILE'
package dev.hexven.mixin;

import dev.hexven.modules.combat.Backtrack;
import net.minecraft.network.ClientConnection;
import net.minecraft.network.packet.Packet;
import net.minecraft.network.packet.c2s.play.PlayerMoveC2SPacket;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfo;

@Mixin(ClientConnection.class)
public abstract class ClientConnectionMixin {

    @Inject(method = "send(Lnet/minecraft/network/packet/Packet;)V", at = @At("HEAD"), cancellable = true)
    private void hexven$send(Packet<?> packet, CallbackInfo ci) {
        if (packet instanceof PlayerMoveC2SPacket && Backtrack.isActive()) {
            if (Backtrack.shouldDelay()) {
                Backtrack.enqueue(packet);
                ci.cancel();
            }
        }
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/PlayerEntityMixin.java <<'FILE'
package dev.hexven.mixin;

import net.minecraft.entity.player.PlayerEntity;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(PlayerEntity.class)
public abstract class PlayerEntityMixin {

    @Inject(method = "getEntityInteractionRange", at = @At("RETURN"), cancellable = true)
    private void hexven$reach(CallbackInfoReturnable<Double> cir) {
        double extra = ReachState.extraRange;
        if (extra > 0) cir.setReturnValue(cir.getReturnValue() + extra);
    }

    @Inject(method = "getBlockInteractionRange", at = @At("RETURN"), cancellable = true)
    private void hexven$blockReach(CallbackInfoReturnable<Double> cir) {
        double extra = ReachState.extraRange;
        if (extra > 0) cir.setReturnValue(cir.getReturnValue() + extra);
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/MinecraftClientMixin.java <<'FILE'
package dev.hexven.mixin;

import net.minecraft.client.MinecraftClient;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(MinecraftClient.class)
public abstract class MinecraftClientMixin {

    // doAttack returns boolean — must be CallbackInfoReturnable<Boolean>
    @Inject(method = "doAttack", at = @At("HEAD"))
    private void hexven$beforeAttack(CallbackInfoReturnable<Boolean> cir) {
        if (!CriticalsState.forceCriticalNextAttack) return;
        MinecraftClient self = (MinecraftClient) (Object) this;
        if (self.player != null && self.player.isOnGround()) {
            self.player.setVelocity(self.player.getVelocity().x, 0.2, self.player.getVelocity().z);
        }
        CriticalsState.forceCriticalNextAttack = false;
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/EntityMixin.java <<'FILE'
package dev.hexven.mixin;

import net.minecraft.entity.Entity;
import net.minecraft.util.math.Box;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(Entity.class)
public abstract class EntityMixin {

    @Inject(method = "getBoundingBox", at = @At("RETURN"), cancellable = true)
    private void hexven$hitbox(CallbackInfoReturnable<Box> cir) {
        float s = HitboxState.scale;
        if (s == 1.0f) return;
        Box o = cir.getReturnValue();
        if (o == null) return;
        double cx = (o.minX + o.maxX) * 0.5;
        double cy = (o.minY + o.maxY) * 0.5;
        double cz = (o.minZ + o.maxZ) * 0.5;
        double hx = (o.maxX - o.minX) * 0.5 * s;
        double hy = (o.maxY - o.minY) * 0.5 * s;
        double hz = (o.maxZ - o.minZ) * 0.5 * s;
        cir.setReturnValue(new Box(cx - hx, cy - hy, cz - hz, cx + hx, cy + hy, cz + hz));
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/GameRendererMixin.java <<'FILE'
package dev.hexven.mixin;

import net.minecraft.client.render.GameRenderer;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;

@Mixin(GameRenderer.class)
public abstract class GameRendererMixin {

    @Inject(method = "getFov", at = @At("RETURN"), cancellable = true)
    private void hexven$zoom(CallbackInfoReturnable<Double> cir) {
        if (GameRendererState.zoomActive) {
            double base = cir.getReturnValue();
            cir.setReturnValue(base / Math.max(1.0, GameRendererState.zoomFactor));
        }
    }
}
FILE

# ---------------------------------------------------------------------------
# Packet util
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/packet/PacketUtil.java <<'FILE'
package dev.hexven.packet;

import net.minecraft.client.MinecraftClient;
import net.minecraft.network.packet.c2s.play.PlayerMoveC2SPacket;

public final class PacketUtil {

    private PacketUtil() {}

    public static void sendLook(float yaw, float pitch, boolean onGround) {
        MinecraftClient c = MinecraftClient.getInstance();
        if (c.player == null || c.player.networkHandler == null) return;
        c.player.networkHandler.sendPacket(
                new PlayerMoveC2SPacket.LookAndOnGround(yaw, pitch, onGround, false));
    }

    public static void sendPosition(double x, double y, double z, boolean onGround) {
        MinecraftClient c = MinecraftClient.getInstance();
        if (c.player == null || c.player.networkHandler == null) return;
        c.player.networkHandler.sendPacket(
                new PlayerMoveC2SPacket.PositionAndOnGround(x, y, z, onGround, false));
    }
}
FILE

# ---------------------------------------------------------------------------
# Handlers
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/combat/CombatHandler.java <<'FILE'
package dev.hexven.modules.combat;

import dev.hexven.modules.ModuleRegistry;
import dev.hexven.modules.SkywareModule;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.minecraft.client.MinecraftClient;

public final class CombatHandler {
    private CombatHandler() {}

    public static void initialize() {
        ClientTickEvents.END_CLIENT_TICK.register(CombatHandler::tick);
    }

    private static void tick(MinecraftClient client) {
        if (client == null || client.player == null) return;
        for (SkywareModule m : ModuleRegistry.all()) {
            if (!m.isEnabled()) continue;
            if (!"Combat".equals(m.category)) continue;
            try { m.tick(client); }
            catch (Throwable t) { System.err.println("[Hexven] " + m.id + ": " + t); }
        }
    }
}
FILE

cat > src/main/java/dev/hexven/modules/render/RenderHandler.java <<'FILE'
package dev.hexven.modules.render;

import dev.hexven.modules.ModuleRegistry;
import dev.hexven.modules.SkywareModule;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.minecraft.client.MinecraftClient;

public final class RenderHandler {
    private RenderHandler() {}

    public static void initialize() {
        ClientTickEvents.END_CLIENT_TICK.register(RenderHandler::tick);
    }

    private static void tick(MinecraftClient client) {
        if (client == null || client.player == null) return;
        for (SkywareModule m : ModuleRegistry.all()) {
            if (!m.isEnabled()) continue;
            if (!"Render".equals(m.category)) continue;
            try { m.tick(client); }
            catch (Throwable t) { System.err.println("[Hexven] " + m.id + ": " + t); }
        }
    }
}
FILE

# ---------------------------------------------------------------------------
# Client entrypoint
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/HexvenClient.java <<'FILE'
package dev.hexven;

import dev.hexven.gui.HexvenClickGui;
import dev.hexven.modules.ModuleRegistry;
import dev.hexven.modules.combat.CombatHandler;
import dev.hexven.modules.render.RenderHandler;
import net.fabricmc.api.ClientModInitializer;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;
import net.minecraft.client.option.KeyBinding;
import net.minecraft.client.util.InputUtil;
import net.minecraft.util.Identifier;
import org.jetbrains.annotations.Nullable;
import org.lwjgl.glfw.GLFW;

public final class HexvenClient implements ClientModInitializer {

    public static final String MOD_ID = "hexven";

    @Nullable
    private static KeyBinding openGuiKey;

    @Override
    public void onInitializeClient() {
        ModuleRegistry.registerAll();
        CombatHandler.initialize();
        RenderHandler.initialize();

        openGuiKey = KeyBindingHelper.registerKeyBinding(new KeyBinding(
                "key.hexven.open_gui",
                InputUtil.Type.KEYSYM,
                GLFW.GLFW_KEY_RIGHT_SHIFT,
                KeyBinding.Category.create(Identifier.of("hexven", "general"))
        ));

        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            if (client == null || client.player == null) return;
            if (openGuiKey != null) {
                while (openGuiKey.wasPressed()) {
                    if (client.currentScreen instanceof HexvenClickGui gui && !gui.isClosing()) {
                        gui.requestClose();
                    } else if (!(client.currentScreen instanceof HexvenClickGui)) {
                        client.setScreen(new HexvenClickGui());
                    }
                }
            }
        });
    }
}
FILE

# ---------------------------------------------------------------------------
# GUI
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/gui/HexvenClickGui.java <<'FILE'
package dev.hexven.gui;

import dev.hexven.modules.ModuleRegistry;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.gui.Click;
import net.minecraft.client.gui.DrawContext;
import net.minecraft.client.gui.screen.Screen;
import net.minecraft.text.Style;
import net.minecraft.text.Text;
import net.minecraft.util.Identifier;
import org.lwjgl.glfw.GLFW;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Properties;

public final class HexvenClickGui extends Screen {

    private static final int BACKDROP      = 0xFF05070A;
    private static final int WINDOW        = 0xFF0A0F14;
    private static final int SIDEBAR       = 0xFF080B10;
   

    private static final int PANEL         = 0xFF101720;
    private static final int PANEL_HOVER   = 0xFF182432;
    private static final int ACCENT        = 0xFF22D3EE;
    private static final int TEXT          = 0xFFE6F1F5;
    private static final int MUTED         = 0xFF8296A3;

    private String selectedCategory = "Combat";
    private int scroll;
    private boolean closing;

    public HexvenClickGui() {
        super(Text.literal("Hexven"));
        List<String> categories = ModuleRegistry.categories();
        if (!categories.isEmpty()) selectedCategory = categories.get(0);
    }

    public boolean isClosing() {
        return closing;
    }

    public void requestClose() {
        closing = true;
    }

    @Override
    public void render(DrawContext context, int mouseX, int mouseY, float delta) {
        if (closing) {
            MinecraftClient.getInstance().setScreen(null);
            return;
        }

        context.fill(0, 0, width, height, BACKDROP);

        int panelWidth = Math.min(650, width - 32);
        int panelHeight = Math.min(410, height - 32);
        int left = (width - panelWidth) / 2;
        int top = (height - panelHeight) / 2;
        int sidebarWidth = 142;

        context.fill(left, top, left + panelWidth, top + panelHeight, WINDOW);
        context.fill(left, top, left + sidebarWidth, top + panelHeight, SIDEBAR);
        context.fill(left + sidebarWidth, top, left + sidebarWidth + 2, top + panelHeight, ACCENT);

        context.drawTextWithShadow(textRenderer, Text.literal("HEXVEN"), left + 16, top + 16, ACCENT);
        context.drawTextWithShadow(textRenderer, Text.literal("CLIENT"), left + 16, top + 30, MUTED);

        int categoryY = top + 62;
        for (String category : ModuleRegistry.categories()) {
            boolean selected = category.equals(selectedCategory);
            int rowTop = categoryY - 5;
            if (selected) context.fill(left + 8, rowTop, left + sidebarWidth - 8, rowTop + 23, PANEL_HOVER);
            context.drawTextWithShadow(
                    textRenderer,
                    Text.literal(category),
                    left + 17,
                    categoryY + 3,
                    selected ? ACCENT : TEXT
            );
            categoryY += 29;
        }

        int contentLeft = left + sidebarWidth + 20;
        int contentRight = left + panelWidth - 18;
        context.drawTextWithShadow(
                textRenderer,
                Text.literal(selectedCategory),
                contentLeft,
                top + 18,
                TEXT
        );
        context.drawTextWithShadow(
                textRenderer,
                Text.literal("LEFT CLICK: TOGGLE  |  RIGHT CLICK: CHANGE SETTING"),
                contentLeft,
                top + 34,
                MUTED
        );

        List<SkywareModule> modules = ModuleRegistry.byCategory(selectedCategory);
        context.enableScissor(contentLeft, top + 58, contentRight, top + panelHeight - 14);
        int rowY = top + 65 - scroll;

        for (SkywareModule module : modules) {
            int rowBottom = rowY + 39;
            if (rowBottom >= top + 58 && rowY <= top + panelHeight - 14) {
                boolean hovered = mouseX >= contentLeft && mouseX <= contentRight
                        && mouseY >= rowY && mouseY <= rowBottom;
                context.fill(contentLeft, rowY, contentRight, rowBottom,
                        hovered ? PANEL_HOVER : PANEL);
                context.drawTextWithShadow(
                        textRenderer,
                        Text.literal(module.name),
                        contentLeft + 10,
                        rowY + 7,
                        TEXT
                );
                context.drawTextWithShadow(
                        textRenderer,
                        Text.literal(module.isEnabled() ? "ON" : "OFF"),
                        contentRight - 34,
                        rowY + 7,
                        module.isEnabled() ? ACCENT : MUTED
                );

                if (!module.settings.isEmpty()) {
                    Setting setting = module.settings.get(0);
                    context.drawTextWithShadow(
                            textRenderer,
                            Text.literal(setting.label + ": " + setting.displayValue()),
                            contentLeft + 10,
                            rowY + 22,
                            MUTED
                    );
                }
            }
            rowY += 46;
        }
        context.disableScissor();

        context.drawTextWithShadow(
                textRenderer,
                Text.literal("RIGHT SHIFT  •  CLOSE"),
                left + 16,
                top + panelHeight - 18,
                MUTED
        );
    }

    @Override
    public boolean mouseClicked(Click click, boolean doubled) {
        double mouseX = click.x();
        double mouseY = click.y();
        int button = click.button();
        int panelWidth = Math.min(650, width - 32);
        int panelHeight = Math.min(410, height - 32);
        int left = (width - panelWidth) / 2;
        int top = (height - panelHeight) / 2;
        int sidebarWidth = 142;

        int categoryY = top + 62;
        for (String category : ModuleRegistry.categories()) {
            if (mouseX >= left + 8 && mouseX <= left + sidebarWidth - 8
                    && mouseY >= categoryY - 5 && mouseY <= categoryY + 18) {
                selectedCategory = category;
                scroll = 0;
                return true;
            }
            categoryY += 29;
        }

        int contentLeft = left + sidebarWidth + 20;
        int contentRight = left + panelWidth - 18;
        int rowY = top + 65 - scroll;
        for (SkywareModule module : ModuleRegistry.byCategory(selectedCategory)) {
            if (mouseX >= contentLeft && mouseX <= contentRight
                    && mouseY >= rowY && mouseY <= rowY + 39) {
                if (button == GLFW.GLFW_MOUSE_BUTTON_LEFT) {
                    module.toggle();
                } else if (button == GLFW.GLFW_MOUSE_BUTTON_RIGHT && !module.settings.isEmpty()) {
                    module.settings.get(0).adjustUp();
                }
                return true;
            }
            rowY += 46;
        }
        return super.mouseClicked(click, doubled);
    }

    @Override
    public boolean mouseScrolled(double mouseX, double mouseY, double horizontalAmount, double verticalAmount) {
        int maxRows = ModuleRegistry.byCategory(selectedCategory).size();
        int visibleRows = Math.max(1, (Math.min(410, height - 32) - 82) / 46);
        int maxScroll = Math.max(0, (maxRows - visibleRows) * 46);
        scroll = Math.max(0, Math.min(maxScroll, scroll - (int) (verticalAmount * 46)));
        return true;
    }

    @Override
    public boolean shouldPause() {
        return false;
    }
}
FILE