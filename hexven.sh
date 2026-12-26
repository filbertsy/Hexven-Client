#!/usr/bin/env bash
# hexven.sh — Hexven Client generator
# Minecraft 1.21.11 · Fabric Loader 0.19.5 · Fabric API 0.141.6+1.21.11
# Java 21 · Gradle 8.10.2 · Loom 1.14
# 14 combat + 15 render modules, sliders, uniform font, chance-gated reach
set -euo pipefail
IFS=$'\n'
shopt -s nullglob

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
cd "$ROOT"

if [[ ! -d .git ]]; then echo "error: not a git repo." >&2; exit 1; fi
if [[ ! -f hexven.sh ]]; then echo "error: hexven.sh not found." >&2; exit 1; fi

echo "[hexven] cleaning workspace"
find . -mindepth 1 -maxdepth 1 -xdev \
  ! -name '.git' ! -name '.github' ! -name '.gitignore' ! -name 'LICENSE' \
  ! -name 'hexven.sh' ! -name 'gradlew' ! -name 'gradlew.bat' ! -name 'gradle' \
  -exec rm -rf -- {} +

mkdir -p \
  src/main/java/dev/hexven/gui \
  src/main/java/dev/hexven/modules/combat \
  src/main/java/dev/hexven/modules/render \
  src/main/java/dev/hexven/mixin \
  src/main/java/dev/hexven/state \
  src/main/java/dev/hexven/packet \
  src/main/resources/assets/hexven/lang \
  gradle/wrapper

# ---------------------------------------------------------------------------
# Gradle
# ---------------------------------------------------------------------------

cat > gradle/wrapper/gradle-wrapper.properties <<'FILE'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.10.2-bin.zip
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
yarn_mappings=1.21.11+build.1
loader_version=0.19.5
fabric_version=0.141.6+1.21.11
loom_version=1.14-SNAPSHOT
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
    "fabricloader": ">=0.19.5",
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
    public final String key, label;
    public final Type type;
    public final float min, max, step;
    private boolean boolVal;
    private float floatVal;
    private int intVal;

    private Setting(String key, String label, Type type, float min, float max, float step) {
        this.key = key; this.label = label; this.type = type;
        this.min = min; this.max = max; this.step = step;
    }
    public static Setting bool(String key, String label, boolean def) {
        Setting s = new Setting(key, label, Type.BOOL, 0f, 1f, 1f); s.boolVal = def; return s;
    }
    public static Setting floatSlider(String key, String label, float def, float min, float max, float step) {
        Setting s = new Setting(key, label, Type.FLOAT, min, max, step); s.floatVal = def; return s;
    }
    public static Setting intSlider(String key, String label, int def, int min, int max) {
        Setting s = new Setting(key, label, Type.INT, min, max, 1f); s.intVal = def; return s;
    }
    public boolean getBool() { return boolVal; }
    public float getFloat() { return floatVal; }
    public int getInt() { return intVal; }
    public void setBool(boolean v) { boolVal = v; }
    public void setFloat(float v) { if (v < min) v = min; if (v > max) v = max; floatVal = v; }
    public void setInt(int v) { if (v < min) v = (int) min; if (v > max) v = (int) max; intVal = v; }
    public float getProgress() {
        return switch (type) {
            case BOOL -> boolVal ? 1f : 0f;
            case FLOAT -> (floatVal - min) / (max - min);
            case INT -> (intVal - min) / (max - min);
        };
    }
    public void setFromProgress(float pct) {
        pct = Math.max(0f, Math.min(1f, pct));
        switch (type) {
            case BOOL -> boolVal = pct >= 0.5f;
            case FLOAT -> setFloat(min + pct * (max - min));
            case INT -> setInt(Math.round(min + pct * (max - min)));
        }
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

cat > src/main/java/dev/hexven/modules/Chance.java <<'FILE'
package dev.hexven.modules;
import java.util.concurrent.ThreadLocalRandom;
public final class Chance {
    private Chance() {}
    public static boolean roll(float pct) {
        if (pct >= 100f) return true;
        if (pct <= 0f) return false;
        return ThreadLocalRandom.current().nextFloat() * 100f < pct;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/SkywareModule.java <<'FILE'
package dev.hexven.modules;

import net.minecraft.client.MinecraftClient;
import java.util.ArrayList;
import java.util.List;

public abstract class SkywareModule {
    public final String id, name, category;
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
        Setting s = Setting.bool(key, label, def); settings.add(s); return s;
    }
    protected Setting slider(String key, String label, float def, float min, float max, float step) {
        Setting s = Setting.floatSlider(key, label, def, min, max, step); settings.add(s); return s;
    }
    protected Setting intSlider(String key, String label, int def, int min, int max) {
        Setting s = Setting.intSlider(key, label, def, min, max); settings.add(s); return s;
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
        // Combat (15)
        add(new KillAura()); add(new Aimbot()); add(new Triggerbot());
        add(new AutoClicker()); add(new Reach()); add(new Velocity());
        add(new Criticals()); add(new AutoTotem()); add(new AutoArmor());
        add(new AutoRod()); add(new AutoShield());
        add(new KeepSprint()); add(new SuperKnockback()); add(new Backtrack());
        // Render (15)
        add(new Fullbright()); add(new ESP()); add(new Tracers());
        add(new Nametags()); add(new Chams()); add(new Xray());
        add(new NoRender()); add(new StorageESP()); add(new HoleESP());
        add(new BlockESP()); add(new ItemESP()); add(new ViewModel());
        add(new Zoom()); add(new HUD()); add(new SkyColor());
    }
    private static void add(SkywareModule m) {
        ALL.add(m);
        BY_CATEGORY.computeIfAbsent(m.category, k -> new ArrayList<>()).add(m);
    }
    public static List<SkywareModule> all() { return ALL; }
    public static List<SkywareModule> byCategory(String c) {
        return BY_CATEGORY.getOrDefault(c, List.of());
    }
    public static List<String> categories() { return new ArrayList<>(BY_CATEGORY.keySet()); }
    public static SkywareModule byId(String id) {
        for (SkywareModule m : ALL) if (m.id.equals(id)) return m;
        return null;
    }
}
FILE

# ---------------------------------------------------------------------------
# CombatUtil
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/combat/CombatUtil.java <<'FILE'
package dev.hexven.modules.combat;

import net.minecraft.client.MinecraftClient;
import net.minecraft.client.network.ClientPlayerEntity;
import net.minecraft.entity.Entity;
import net.minecraft.entity.LivingEntity;
import net.minecraft.entity.mob.Monster;
import net.minecraft.entity.player.PlayerEntity;
import net.minecraft.network.packet.c2s.play.PlayerMoveC2SPacket;
import net.minecraft.util.Hand;
import net.minecraft.util.hit.HitResult;
import net.minecraft.util.math.MathHelper;
import net.minecraft.util.math.Vec3d;
import net.minecraft.world.RaycastContext;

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
        Vec3d tc = target.getEntityPos().add(0, target.getHeight() * 0.5, 0);
        Vec3d diff = tc.subtract(eye);
        if (diff.lengthSquared() < 1e-6) return 0f;
        Vec3d look = player.getRotationVec(1.0f);
        double dot = MathHelper.clamp(diff.normalize().dotProduct(look), -1.0, 1.0);
        return (float) Math.toDegrees(Math.acos(dot));
    }

    public static float[] rotationsTo(ClientPlayerEntity player, Entity target) {
        Vec3d eye = player.getEyePos();
        Vec3d te = new Vec3d(target.getX(), target.getEyeY(), target.getZ());
        Vec3d diff = te.subtract(eye);
        double h = Math.sqrt(diff.x * diff.x + diff.z * diff.z);
        float yaw = (float) (Math.toDegrees(Math.atan2(diff.z, diff.x)) - 90.0);
        float pitch = (float) -Math.toDegrees(Math.atan2(diff.y, h));
        return new float[]{yaw, pitch};
    }

    /** Applies a bounded per-tick rotation step. */
    public static boolean aimAt(MinecraftClient client, Entity target, float speed) {
        ClientPlayerEntity player = client.player;
        if (player == null || target == null) return false;
        float[] rot = rotationsTo(player, target);
        float maxDelta = 12.0f;
        float f = MathHelper.clamp(speed, 0.01f, 1.0f);
        float yd = MathHelper.wrapDegrees(rot[0] - player.getYaw()) * f;
        float pd = (rot[1] - player.getPitch()) * f;
        yd = MathHelper.clamp(yd, -maxDelta, maxDelta);
        pd = MathHelper.clamp(pd, -maxDelta, maxDelta);
        player.setYaw(player.getYaw() + yd);
        player.setPitch(MathHelper.clamp(player.getPitch() + pd, -90f, 90f));
        return true;
    }

    public static boolean hasLineOfSight(MinecraftClient client, Entity target) {
        ClientPlayerEntity player = client.player;
        if (player == null || client.world == null || target == null) return false;
        Vec3d eye = player.getEyePos();
        Vec3d targetCenter = new Vec3d(
                target.getX(),
                target.getY() + target.getHeight() * 0.5,
                target.getZ());
        HitResult hit = client.world.raycast(new RaycastContext(
                eye, targetCenter,
                RaycastContext.ShapeType.COLLIDER,
                RaycastContext.FluidHandling.NONE,
                player));
        return hit.getType() == HitResult.Type.MISS;
    }

    public static Entity findTarget(MinecraftClient client, float fov, double range,
                                    boolean players, boolean mobs, boolean others) {
        ClientPlayerEntity player = client.player;
        if (player == null || client.world == null) return null;
        Entity best = null;
        double bestSq = range * range;
        for (Entity e : client.world.getEntities()) {
            if (!isValidTarget(e, player, players, mobs, others)) continue;
            double sq = player.squaredDistanceTo(e);
            if (sq > bestSq) continue;
            if (angleTo(player, e) > fov * 0.5f) continue;
            if (!hasLineOfSight(client, e)) continue;
            bestSq = sq;
            best = e;
        }
        return best;
    }

    public static boolean attackIfReady(MinecraftClient client, Entity target) {
        ClientPlayerEntity player = client.player;
        if (player == null || target == null || client.interactionManager == null) return false;
        if (player.getAttackCooldownProgress(0.5f) < 1.0f) return false;

        if (player.networkHandler != null) {
            player.networkHandler.sendPacket(new PlayerMoveC2SPacket.LookAndOnGround(
                    player.getYaw(), player.getPitch(), player.isOnGround(), false));
        }

        client.interactionManager.attackEntity(player, target);
        player.swingHand(Hand.MAIN_HAND);
        return true;
    }
}
FILE

# ---------------------------------------------------------------------------
# Combat modules — 15
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/modules/combat/KillAura.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.modules.Chance;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;
public final class KillAura extends SkywareModule {
    private final Setting range = slider("range","Range",4.5f,2.0f,6.0f,0.1f);
    private final Setting fov = slider("fov","FOV",120f,10f,360f,5f);
    private final Setting cps = slider("cps","CPS",10f,1f,20f,1f);
    private final Setting speed = slider("speed","Aim Speed",0.35f,0.05f,1.0f,0.05f);
    private final Setting chance = slider("chance","Chance %",50f,0f,100f,5f);
    private final Setting players = bool("players","Players",true);
    private final Setting mobs = bool("mobs","Mobs",true);
    private final Setting others = bool("others","Others",false);
    private long lastAttack = 0L;
    public KillAura() { super("killaura","KillAura","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        if (!Chance.roll(chance.getFloat())) return;
        Entity t = CombatUtil.findTarget(client, fov.getFloat(), range.getFloat(),
                players.getBool(), mobs.getBool(), others.getBool());
        if (t == null) return;
        CombatUtil.aimAt(client, t, speed.getFloat());
        long interval = (long)(1000.0 / Math.max(1f, cps.getFloat()));
        long now = System.currentTimeMillis();
        if (now - lastAttack < interval) return;
        if (CombatUtil.attackIfReady(client, t)) lastAttack = now;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Aimbot.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.modules.Chance;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;
public final class Aimbot extends SkywareModule {
    private final Setting range = slider("range","Range",6.0f,2.0f,10.0f,0.5f);
    private final Setting fov = slider("fov","FOV",90f,10f,360f,5f);
    private final Setting speed = slider("speed","Aim Speed",0.5f,0.05f,1.0f,0.05f);
    private final Setting chance = slider("chance","Chance %",50f,0f,100f,5f);
    private final Setting players = bool("players","Players",true);
    private final Setting mobs = bool("mobs","Mobs",true);
    private final Setting others = bool("others","Others",false);
    public Aimbot() { super("aimbot","Aimbot","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (!Chance.roll(chance.getFloat())) return;
        Entity t = CombatUtil.findTarget(client, fov.getFloat(), range.getFloat(),
                players.getBool(), mobs.getBool(), others.getBool());
        if (t != null) CombatUtil.aimAt(client, t, speed.getFloat());
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Triggerbot.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.modules.Chance;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.entity.Entity;
import net.minecraft.util.hit.EntityHitResult;
import net.minecraft.util.hit.HitResult;
import net.minecraft.util.math.Vec3d;
import net.minecraft.world.RaycastContext;
import java.util.concurrent.ThreadLocalRandom;
public final class Triggerbot extends SkywareModule {
    private final Setting rangeMin = slider("rangeMin","Min Range",2.0f,1.0f,6.0f,0.1f);
    private final Setting rangeMax = slider("rangeMax","Max Range",4.3f,1.0f,6.0f,0.1f);
    private final Setting fov = slider("fov","FOV",12f,1f,90f,1f);
    private final Setting cpsMin = slider("cpsMin","Min CPS",8f,1f,20f,1f);
    private final Setting cpsMax = slider("cpsMax","Max CPS",13f,1f,20f,1f);
    private final Setting chance = slider("chance","Chance %",50f,0f,100f,5f);
    private final Setting players = bool("players","Players",true);
    private final Setting mobs = bool("mobs","Mobs",true);
    private final Setting others = bool("others","Others",false);
    private final Setting crosshair = bool("crosshair","Crosshair Only",true);
    private final Setting skipSwing = bool("skipSwing","Skip While Swinging",true);
    private final Setting skipWalls = bool("skipWalls","Skip Through Walls",true);
    private long nextAttackAt = 0L;
    public Triggerbot() { super("triggerbot","Triggerbot","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        if (!Chance.roll(chance.getFloat())) return;
        long now = System.currentTimeMillis();
        if (now < nextAttackAt) return;
        Entity target;
        if (crosshair.getBool()) {
            if (!(client.crosshairTarget instanceof EntityHitResult ehr)) return;
            target = ehr.getEntity();
            if (!CombatUtil.isValidTarget(target, client.player,
                    players.getBool(), mobs.getBool(), others.getBool())) return;
        } else {
            target = CombatUtil.findTarget(client, fov.getFloat(), rangeMax.getFloat(),
                    players.getBool(), mobs.getBool(), others.getBool());
            if (target == null) return;
        }
        double d = client.player.squaredDistanceTo(target);
        if (d < rangeMin.getFloat() * rangeMin.getFloat()) return;
        if (d > rangeMax.getFloat() * rangeMax.getFloat()) return;
        if (skipSwing.getBool() && client.player.handSwinging) return;
        if (skipWalls.getBool() && hasWall(client, target)) return;
        long minMs = (long)(1000.0 / Math.max(1f, cpsMax.getFloat()));
        long maxMs = (long)(1000.0 / Math.max(1f, cpsMin.getFloat()));
        long jitter = ThreadLocalRandom.current().nextLong(minMs, Math.max(minMs + 1, maxMs + 1));
        if (CombatUtil.attackIfReady(client, target)) nextAttackAt = now + jitter;
    }
    private static boolean hasWall(MinecraftClient client, Entity target) {
        if (client.player == null) return false;
        Vec3d eye = client.player.getEyePos();
        Vec3d tc = new Vec3d(target.getX(), target.getEyeY() * 0.5 + target.getY() * 0.5, target.getZ());
        HitResult hit = client.world.raycast(new RaycastContext(
                eye, tc, RaycastContext.ShapeType.COLLIDER,
                RaycastContext.FluidHandling.NONE, client.player));
        return hit.getType() == HitResult.Type.BLOCK;
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/AutoClicker.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.util.Hand;
import net.minecraft.util.hit.BlockHitResult;
import net.minecraft.util.hit.EntityHitResult;
import java.util.concurrent.ThreadLocalRandom;
public final class AutoClicker extends SkywareModule {
    private final Setting cpsLeftMin = slider("cpsLeftMin","Left Min CPS",8f,1f,20f,1f);
    private final Setting cpsLeftMax = slider("cpsLeftMax","Left Max CPS",13f,1f,20f,1f);
    private final Setting cpsRightMin = slider("cpsRightMin","Right Min CPS",8f,1f,20f,1f);
    private final Setting cpsRightMax = slider("cpsRightMax","Right Max CPS",13f,1f,20f,1f);
    private final Setting onlyCrit = bool("onlyCrit","Only When Falling",false);
    private long nextLeftAt = 0L, nextRightAt = 0L;
    public AutoClicker() { super("autoclicker","AutoClicker","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.interactionManager == null) return;
        long now = System.currentTimeMillis();
        if (client.options.attackKey.isPressed() && now >= nextLeftAt) {
            if (!onlyCrit.getBool() || !client.player.isOnGround()) {
                if (client.crosshairTarget instanceof EntityHitResult ehr
                        && client.player.getAttackCooldownProgress(0.5f) >= 1.0f) {
                    client.interactionManager.attackEntity(client.player, ehr.getEntity());
                }
                client.player.swingHand(Hand.MAIN_HAND);
                nextLeftAt = now + interval(cpsLeftMin.getFloat(), cpsLeftMax.getFloat());
            }
        }
        if (client.options.useKey.isPressed() && now >= nextRightAt) {
            boolean handled = false;
            if (client.crosshairTarget instanceof BlockHitResult bhr) {
                client.interactionManager.interactBlock(client.player, Hand.MAIN_HAND, bhr);
                client.player.swingHand(Hand.MAIN_HAND);
                handled = true;
            } else if (client.crosshairTarget instanceof EntityHitResult ehr) {
                client.interactionManager.interactEntity(client.player, ehr.getEntity(), Hand.MAIN_HAND);
                handled = true;
            } else {
                client.interactionManager.interactItem(client.player, Hand.MAIN_HAND);
                handled = true;
            }
            if (handled) nextRightAt = now + interval(cpsRightMin.getFloat(), cpsRightMax.getFloat());
        }
    }
    private static long interval(float minCps, float maxCps) {
        if (maxCps < minCps) { float t = minCps; minCps = maxCps; maxCps = t; }
        long fast = (long)(1000.0 / Math.max(1f, maxCps));
        long slow = (long)(1000.0 / Math.max(1f, minCps));
        return ThreadLocalRandom.current().nextLong(fast, Math.max(fast + 1, slow + 1));
    }
}

FILE
cat > src/main/java/dev/hexven/modules/combat/Reach.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.state.ReachState;
import dev.hexven.modules.Chance;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Reach extends SkywareModule {
    private final Setting range = slider("range","Reach",3.6f,3.0f,6.0f,0.1f);
    private final Setting chance = slider("chance","Chance %",35f,0f,100f,5f);
    public Reach() { super("reach","Reach","Combat"); }
    @Override protected void onDisable() { ReachState.extraRange = 0f; }
    @Override public void tick(MinecraftClient client) {
        if (!Chance.roll(chance.getFloat())) { ReachState.extraRange = 0f; return; }
        ReachState.extraRange = Math.max(0f, range.getFloat() - 3.0f);
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Velocity.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.modules.Chance;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.network.ClientPlayerEntity;
public final class Velocity extends SkywareModule {
    private static volatile boolean active = false;
    private static volatile float horizontal = 0f, vertical = 0f;
    private final Setting h = slider("horizontal","Horizontal",0.0f,0.0f,100.0f,5.0f);
    private final Setting v = slider("vertical","Vertical",0.0f,0.0f,100.0f,5.0f);
    private final Setting chance = slider("chance","Chance %",60f,0f,100f,5f);
    public Velocity() { super("velocity","Velocity","Combat"); }
    public static boolean isActive() { return active; }
    @Override protected void onEnable() { active = true; }
    @Override protected void onDisable() { active = false; }
    @Override public void tick(MinecraftClient client) {
        if (!Chance.roll(chance.getFloat())) { horizontal = 1f; vertical = 1f; return; }
        horizontal = h.getFloat() / 100.0f;
        vertical = v.getFloat() / 100.0f;
    }
    public static void applyTo(ClientPlayerEntity p) {
        if (p == null) return;
        if (p.hurtTime <= 0 || p.hurtTime > 2) return;
        p.setVelocity(p.getVelocity().x * horizontal, p.getVelocity().y * vertical, p.getVelocity().z * horizontal);
    }
}
FILE

cat > src/main/java/dev/hexven/modules/combat/Criticals.java <<'FILE'
package dev.hexven.modules.combat;
import dev.hexven.state.CriticalsState;
import dev.hexven.modules.Chance;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Criticals extends SkywareModule {
    private final Setting chance = slider("chance","Chance %",50f,0f,100f,5f);
    public Criticals() { super("criticals","Criticals","Combat"); }
    @Override protected void onDisable() { CriticalsState.forceCriticalNextAttack = false; }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null) return;
        if (!Chance.roll(chance.getFloat())) return;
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
    private final Setting health = slider("health","Health Threshold",10f,1f,20f,1f);
    public AutoTotem() { super("autototem","AutoTotem","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.interactionManager == null) return;
        if (client.player.getOffHandStack().isOf(Items.TOTEM_OF_UNDYING)) return;
        int slot = find(client);
        if (slot < 0) return;
        client.interactionManager.clickSlot(client.player.currentScreenHandler.syncId,
                slot, 40, SlotActionType.SWAP, client.player);
    }
    private static int find(MinecraftClient client) {
        for (int i = 0; i < 9; i++)
            if (client.player.getInventory().getStack(i).isOf(Items.TOTEM_OF_UNDYING)) return i;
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
    public AutoArmor() { super("autoarmor","AutoArmor","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.interactionManager == null) return;
        for (EquipmentSlot slot : new EquipmentSlot[]{
                EquipmentSlot.HEAD, EquipmentSlot.CHEST, EquipmentSlot.LEGS, EquipmentSlot.FEET}) {
            if (!client.player.getEquippedStack(slot).isEmpty()) continue;
            int best = best(client, slot);
            if (best < 0) continue;
            client.interactionManager.clickSlot(client.player.currentScreenHandler.syncId,
                    best, 36 + idx(slot), SlotActionType.SWAP, client.player);
            return;
        }
    }
    private static int idx(EquipmentSlot s) {
        return switch (s) { case HEAD -> 3; case CHEST -> 2; case LEGS -> 1; case FEET -> 0; default -> 0; };
    }
    private static int best(MinecraftClient client, EquipmentSlot slot) {
        int b = -1, bs = -1;
        for (int i = 0; i < 36; i++) {
            ItemStack st = client.player.getInventory().getStack(i);
            EquippableComponent eq = st.get(DataComponentTypes.EQUIPPABLE);
            if (eq == null || !eq.slot().equals(slot)) continue;
            int sc = st.getMaxDamage();
            if (sc > bs) { bs = sc; b = i; }
        }
        return b;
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
import net.minecraft.util.Hand;
public final class AutoRod extends SkywareModule {
    private final Setting range = slider("range","Range",8.0f,3.0f,16.0f,0.5f);
    public AutoRod() { super("autorod","AutoRod","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        Entity t = CombatUtil.findTarget(client, 90f, range.getFloat(), true, true, false);
        if (t == null) return;
        int rod = find(client);
        if (rod < 0) return;
        if (client.player.getInventory().getSelectedSlot() != rod) {
            client.player.getInventory().setSelectedSlot(rod); return;
        }
        if (client.interactionManager != null) {
            client.interactionManager.interactItem(client.player, Hand.MAIN_HAND);
            client.player.swingHand(Hand.MAIN_HAND);
        }
    }
    private static int find(MinecraftClient client) {
        for (int i = 0; i < 9; i++)
            if (client.player.getInventory().getStack(i).getItem() instanceof FishingRodItem) return i;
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
    private final Setting range = slider("range","Range",4.0f,2.0f,6.0f,0.1f);
    public AutoShield() { super("autoshield","AutoShield","Combat"); }
    @Override public void tick(MinecraftClient client) {
        if (client.player == null || client.world == null) return;
        boolean has = client.player.getOffHandStack().isOf(Items.SHIELD)
                || client.player.getMainHandStack().isOf(Items.SHIELD);
        if (!has) return;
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
    public KeepSprint() { super("keepsprint","KeepSprint","Combat"); }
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
    private final Setting damage = slider("damage","Damage Boost",1.0f,0.5f,2.0f,0.1f);
    public SuperKnockback() { super("superknockback","SuperKnockback","Combat"); }
    @Override public void tick(MinecraftClient client) { /* TODO(impl) */ }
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
    private final Setting delay = slider("delay","Delay (ms)",100f,50f,500f,10f);
    public Backtrack() { super("backtrack","Backtrack","Combat"); }
    public static boolean isActive() { return active; }
    @Override protected void onEnable() { active = true; }
    @Override protected void onDisable() { active = false; flush(); }
    @Override public void tick(MinecraftClient client) {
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
# Render state + modules (unchanged from previous version)
# ---------------------------------------------------------------------------

cat > src/main/java/dev/hexven/state/HitboxState.java <<'FILE'
package dev.hexven.state;
public final class HitboxState { public static volatile float scale = 1.0f; private HitboxState() {} }
FILE
cat > src/main/java/dev/hexven/state/ReachState.java <<'FILE'
package dev.hexven.state;
public final class ReachState { public static volatile float extraRange = 0f; private ReachState() {} }
FILE
cat > src/main/java/dev/hexven/state/CriticalsState.java <<'FILE'
package dev.hexven.state;
public final class CriticalsState { public static volatile boolean forceCriticalNextAttack = false; private CriticalsState() {} }
FILE
cat > src/main/java/dev/hexven/state/GameRendererState.java <<'FILE'
package dev.hexven.state;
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

cat > src/main/java/dev/hexven/modules/render/Fullbright.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.state.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Fullbright extends SkywareModule {
    private final Setting gamma = slider("gamma","Gamma",10.0f,1.0f,20.0f,0.5f);
    private float saved = -1f;
    public Fullbright() { super("fullbright","Fullbright","Render"); }
    @Override protected void onEnable() {
        MinecraftClient c = MinecraftClient.getInstance();
        if (c != null && c.options != null) saved = c.options.getGamma().getValue().floatValue();
        GameRendererState.fullbright = true;
    }
    @Override protected void onDisable() {
        GameRendererState.fullbright = false;
        MinecraftClient c = MinecraftClient.getInstance();
        if (c != null && c.options != null && saved >= 0f) c.options.getGamma().setValue((double) saved);
    }
    @Override public void tick(MinecraftClient client) {
        if (client.options != null) client.options.getGamma().setValue((double) gamma.getFloat());
    }
}
FILE

cat > src/main/java/dev/hexven/modules/render/ESP.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class ESP extends SkywareModule {
    private final Setting players = bool("players","Players",true);
    private final Setting mobs = bool("mobs","Mobs",true);
    private final Setting items = bool("items","Items",false);
    private final Setting range = slider("range","Range",64f,16f,256f,8f);
    private final Setting color = intSlider("color","Color (RGB)",0xFF00FF,0,0xFFFFFF);
    public ESP() { super("esp","ESP","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Tracers.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Tracers extends SkywareModule {
    private final Setting players = bool("players","Players",true);
    private final Setting mobs = bool("mobs","Mobs",true);
    private final Setting range = slider("range","Range",128f,16f,256f,8f);
    private final Setting origin = bool("origin","Origin Bottom",true);
    public Tracers() { super("tracers","Tracers","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Nametags.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Nametags extends SkywareModule {
    private final Setting health = bool("health","Health",true);
    private final Setting distance = bool("distance","Distance",true);
    private final Setting armor = bool("armor","Armor",true);
    private final Setting scale = slider("scale","Scale",1.0f,0.5f,3.0f,0.1f);
    public Nametags() { super("nametags","Nametags","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Chams.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Chams extends SkywareModule {
    private final Setting players = bool("players","Players",true);
    private final Setting mobs = bool("mobs","Mobs",true);
    private final Setting color = intSlider("color","Color (RGB)",0xFF00FF,0,0xFFFFFF);
    private final Setting alpha = slider("alpha","Alpha",0.5f,0.1f,1.0f,0.05f);
    public Chams() { super("chams","Chams","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/Xray.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.state.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class Xray extends SkywareModule {
    private final Setting ores = bool("ores","Ores",true);
    private final Setting lava = bool("lava","Lava",false);
    public Xray() { super("xray","Xray","Render"); }
    @Override protected void onEnable() { GameRendererState.xray = true; }
    @Override protected void onDisable() { GameRendererState.xray = false; }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/NoRender.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class NoRender extends SkywareModule {
    private final Setting fire = bool("fire","Fire",true);
    private final Setting portal = bool("portal","Portal",true);
    private final Setting pumpkin = bool("pumpkin","Pumpkin",true);
    private final Setting hurtCam = bool("hurtCam","Hurt Cam",true);
    private final Setting particles = bool("particles","Particles",false);
    public NoRender() { super("norender","NoRender","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/StorageESP.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class StorageESP extends SkywareModule {
    private final Setting chests = bool("chests","Chests",true);
    private final Setting barrels = bool("barrels","Barrels",true);
    private final Setting shulkers = bool("shulkers","Shulkers",true);
    private final Setting range = slider("range","Range",64f,16f,128f,8f);
    public StorageESP() { super("storageesp","StorageESP","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/HoleESP.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class HoleESP extends SkywareModule {
    private final Setting range = slider("range","Range",8f,2f,32f,1f);
    private final Setting color = intSlider("color","Color (RGB)",0x00FF00,0,0xFFFFFF);
    private final Setting alpha = slider("alpha","Alpha",0.5f,0.1f,1.0f,0.05f);
    public HoleESP() { super("holeesp","HoleESP","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/BlockESP.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class BlockESP extends SkywareModule {
    private final Setting range = slider("range","Range",32f,8f,128f,4f);
    private final Setting color = intSlider("color","Color (RGB)",0xFFFF00,0,0xFFFFFF);
    private final Setting list = bool("customList","Custom Block List",false);
    public BlockESP() { super("blockesp","BlockESP","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/ItemESP.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class ItemESP extends SkywareModule {
    private final Setting range = slider("range","Range",32f,8f,128f,4f);
    private final Setting labels = bool("labels","Labels",true);
    private final Setting color = intSlider("color","Color (RGB)",0xFFAA00,0,0xFFFFFF);
    public ItemESP() { super("itemesp","ItemESP","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/ViewModel.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.state.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class ViewModel extends SkywareModule {
    private final Setting scale = slider("scale","Scale",1.0f,0.5f,2.0f,0.05f);
    private final Setting posX = slider("posX","Pos X",0f,-1f,1f,0.05f);
    private final Setting posY = slider("posY","Pos Y",0f,-1f,1f,0.05f);
    private final Setting posZ = slider("posZ","Pos Z",0f,-1f,1f,0.05f);
    public ViewModel() { super("viewmodel","ViewModel","Render"); }
    @Override protected void onDisable() { GameRendererState.viewmodelScale = 1.0f; }
    @Override public void tick(MinecraftClient client) { GameRendererState.viewmodelScale = scale.getFloat(); }
}
FILE

cat > src/main/java/dev/hexven/modules/render/Zoom.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.state.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import org.lwjgl.glfw.GLFW;
public final class Zoom extends SkywareModule {
    private final Setting factor = slider("factor","Zoom Factor",4.0f,2.0f,10.0f,0.5f);
    private final Setting key = intSlider("key","Key (GLFW)",GLFW.GLFW_KEY_C,0,400);
    public Zoom() { super("zoom","Zoom","Render"); }
    @Override protected void onDisable() { GameRendererState.zoomActive = false; GameRendererState.zoomFactor = 1.0f; }
    @Override public void tick(MinecraftClient client) {
        if (client.getWindow() == null) return;
        long h = client.getWindow().getHandle();
        boolean down = GLFW.glfwGetKey(h, key.getInt()) == GLFW.GLFW_PRESS;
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
    private final Setting coords = bool("coords","Coordinates",true);
    private final Setting fps = bool("fps","FPS",true);
    private final Setting armor = bool("armor","Armor",true);
    private final Setting potions = bool("potions","Potions",true);
    private final Setting watermark = bool("watermark","Watermark",true);
    private final Setting color = intSlider("color","Color (RGB)",0x56D9F5,0,0xFFFFFF);
    public HUD() { super("hud","HUD","Render"); }
    @Override public void tick(MinecraftClient client) {}
}
FILE

cat > src/main/java/dev/hexven/modules/render/SkyColor.java <<'FILE'
package dev.hexven.modules.render;
import dev.hexven.state.GameRendererState;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
public final class SkyColor extends SkywareModule {
    private final Setting color = intSlider("color","Sky Color (RGB)",0x1122FF,0,0xFFFFFF);
    private final Setting time = intSlider("time","Time (0-24000)",6000,0,24000);
    public SkyColor() { super("skycolor","SkyColor","Render"); }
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
            if (Backtrack.shouldDelay()) { Backtrack.enqueue(packet); ci.cancel(); }
        }
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/PlayerEntityMixin.java <<'FILE'
package dev.hexven.mixin;
import dev.hexven.state.ReachState;
import net.minecraft.entity.player.PlayerEntity;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;
@Mixin(PlayerEntity.class)
public abstract class PlayerEntityMixin {
    @Inject(method = "getEntityInteractionRange", at = @At("RETURN"), cancellable = true)
    private void hexven$reach(CallbackInfoReturnable<Double> cir) {
        double e = ReachState.extraRange;
        if (e > 0) cir.setReturnValue(cir.getReturnValue() + e);
    }
    @Inject(method = "getBlockInteractionRange", at = @At("RETURN"), cancellable = true)
    private void hexven$blockReach(CallbackInfoReturnable<Double> cir) {
        double e = ReachState.extraRange;
        if (e > 0) cir.setReturnValue(cir.getReturnValue() + e);
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/MinecraftClientMixin.java <<'FILE'
package dev.hexven.mixin;
import dev.hexven.state.CriticalsState;
import net.minecraft.client.MinecraftClient;
import org.spongepowered.asm.mixin.Mixin;
import org.spongepowered.asm.mixin.injection.At;
import org.spongepowered.asm.mixin.injection.Inject;
import org.spongepowered.asm.mixin.injection.callback.CallbackInfoReturnable;
@Mixin(MinecraftClient.class)
public abstract class MinecraftClientMixin {
    @Inject(method = "doAttack", at = @At("HEAD"))
    private void hexven$beforeAttack(CallbackInfoReturnable<Boolean> cir) {
        if (!CriticalsState.forceCriticalNextAttack) return;
        MinecraftClient self = (MinecraftClient) (Object) this;
        if (self.player != null && self.player.isOnGround())
            self.player.setVelocity(self.player.getVelocity().x, 0.2, self.player.getVelocity().z);
        CriticalsState.forceCriticalNextAttack = false;
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/EntityMixin.java <<'FILE'
package dev.hexven.mixin;
import dev.hexven.state.HitboxState;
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
        double cx = (o.minX + o.maxX) * 0.5, cy = (o.minY + o.maxY) * 0.5, cz = (o.minZ + o.maxZ) * 0.5;
        double hx = (o.maxX - o.minX) * 0.5 * s, hy = (o.maxY - o.minY) * 0.5 * s, hz = (o.maxZ - o.minZ) * 0.5 * s;
        cir.setReturnValue(new Box(cx - hx, cy - hy, cz - hz, cx + hx, cy + hy, cz + hz));
    }
}
FILE

cat > src/main/java/dev/hexven/mixin/GameRendererMixin.java <<'FILE'
package dev.hexven.mixin;
import dev.hexven.state.GameRendererState;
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
        c.player.networkHandler.sendPacket(new PlayerMoveC2SPacket.LookAndOnGround(yaw, pitch, onGround, false));
    }
    public static void sendPosition(double x, double y, double z, boolean onGround) {
        MinecraftClient c = MinecraftClient.getInstance();
        if (c.player == null || c.player.networkHandler == null) return;
        c.player.networkHandler.sendPacket(new PlayerMoveC2SPacket.PositionAndOnGround(x, y, z, onGround, false));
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
    public static void initialize() { ClientTickEvents.END_CLIENT_TICK.register(CombatHandler::tick); }
    private static void tick(MinecraftClient client) {
        if (client == null || client.player == null) return;
        for (SkywareModule m : ModuleRegistry.all()) {
            if (!m.isEnabled() || !"Combat".equals(m.category)) continue;
            try { m.tick(client); } catch (Throwable t) { System.err.println("[Hexven] " + m.id + ": " + t); }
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
    public static void initialize() { ClientTickEvents.END_CLIENT_TICK.register(RenderHandler::tick); }
    private static void tick(MinecraftClient client) {
        if (client == null || client.player == null) return;
        for (SkywareModule m : ModuleRegistry.all()) {
            if (!m.isEnabled() || !"Render".equals(m.category)) continue;
            try { m.tick(client); } catch (Throwable t) { System.err.println("[Hexven] " + m.id + ": " + t); }
        }
    }
}
FILE

# ---------------------------------------------------------------------------
# Entrypoint + GUI (uniform font + sliders)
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
    @Nullable private static KeyBinding openGuiKey;
    @Override public void onInitializeClient() {
        ModuleRegistry.registerAll();
        CombatHandler.initialize();
        RenderHandler.initialize();
        openGuiKey = KeyBindingHelper.registerKeyBinding(new KeyBinding(
                "key.hexven.open_gui", InputUtil.Type.KEYSYM,
                GLFW.GLFW_KEY_RIGHT_SHIFT, KeyBinding.Category.create(Identifier.of("hexven", "general"))));
        ClientTickEvents.END_CLIENT_TICK.register(client -> {
            if (client == null || client.player == null) return;
            if (openGuiKey != null) {
                while (openGuiKey.wasPressed()) {
                    if (client.currentScreen instanceof HexvenClickGui gui && !gui.isClosing())
                        gui.requestClose();
                    else if (!(client.currentScreen instanceof HexvenClickGui))
                        client.setScreen(new HexvenClickGui());
                }
            }
        });
    }
}
FILE

cat > src/main/java/dev/hexven/gui/HexvenClickGui.java <<'FILE'
package dev.hexven.gui;
import dev.hexven.modules.ModuleRegistry;
import dev.hexven.modules.Setting;
import dev.hexven.modules.SkywareModule;
import net.minecraft.client.MinecraftClient;
import net.minecraft.client.gui.DrawContext;
import net.minecraft.client.gui.screen.Screen;
import net.minecraft.client.gui.Click;
import net.minecraft.client.input.KeyInput;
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
    private static final int BACKDROP=0xFF05070A,WINDOW=0xFF0A0F14,SIDEBAR=0xFF080B10;
    private static final int SURFACE=0xFF111820,SURFACE_HOVER=0xFF18222E,BORDER=0xFF1E2A38;
    private static final int CYAN=0xFF56D9F5,WHITE=0xFFE8F0FA,MUTED=0xFF7F91A8;
    private static final long OPEN_MS=240L,CLOSE_MS=190L;
    private static final int WINDOW_MAX_W=472,WINDOW_MAX_H=420,SIDEBAR_W=116,PAD=19;
    private static final Style SANS = Style.EMPTY;
    private String selectedCategory="Combat";
    private long openedAt=-1L,closingAt=-1L;
    private int scrollOffset=0;
    private int cachedLeft,cachedTop,cachedWindowW,cachedWindowH,cachedListTop,cachedListBottom,cachedContentHeight;
    private Setting draggingSetting;
    private int draggingTrackX, draggingTrackW;
    public HexvenClickGui() {
        super(Text.literal("Hexven"));
        List<String> cats=ModuleRegistry.categories();
        if(!cats.isEmpty()&&!cats.contains(selectedCategory)) selectedCategory=cats.get(0);
        loadStates();
    }
    public boolean isClosing(){return closingAt>=0L;}
    public void requestClose(){if(closingAt<0L)closingAt=System.currentTimeMillis();}
    private static float clamp01(float v){return v<0?0:(v>1?1:v);}
    private static float easeOut(float v){float t=clamp01(v);return 1f-(float)Math.pow(1-t,3);}
    private float currentScale(long now){
        if(openedAt<0L)return 0.965f;
        float open=easeOut((now-openedAt)/(float)OPEN_MS);
        float vis=closingAt<0L?open:1f-easeOut((now-closingAt)/(float)CLOSE_MS);
        return 0.965f+0.035f*vis;
    }
    private double[] logicalMouse(double mx,double my,long now){
        float s=currentScale(now);double cx=width/2.0,cy=height/2.0;
        return new double[]{(mx-cx)/s+cx,(my-cy)/s+cy};
    }
    private static Path statePath(){return MinecraftClient.getInstance().runDirectory.toPath().resolve("config").resolve("hexven.properties");}
    private void loadStates(){
        Path p=statePath();if(!Files.isRegularFile(p))return;Properties pr=new Properties();
        try(InputStream in=Files.newInputStream(p)){pr.load(in);}catch(IOException e){return;}
        for(SkywareModule m:ModuleRegistry.all()){
            String v=pr.getProperty("module."+m.id+".enabled");
            if(v!=null)m.setEnabled(v.equalsIgnoreCase("true"));
            for(Setting s:m.settings){
                String sv=pr.getProperty("module."+m.id+"."+s.key);if(sv==null)continue;
                try{switch(s.type){case BOOL->s.setBool(sv.equalsIgnoreCase("true"));case FLOAT->s.setFloat(Float.parseFloat(sv));case INT->s.setInt(Integer.parseInt(sv));}}catch(NumberFormatException ignored){}
            }
        }
    }
    private void saveStates(){
        Path p=statePath();Properties pr=new Properties();
        for(SkywareModule m:ModuleRegistry.all()){
            pr.setProperty("module."+m.id+".enabled",Boolean.toString(m.isEnabled()));
            for(Setting s:m.settings){
                String k="module."+m.id+"."+s.key;
                switch(s.type){case BOOL->pr.setProperty(k,Boolean.toString(s.getBool()));case FLOAT->pr.setProperty(k,Float.toString(s.getFloat()));case INT->pr.setProperty(k,Integer.toString(s.getInt()));}
            }
        }
        try{Files.createDirectories(p.getParent());try(OutputStream out=Files.newOutputStream(p)){pr.store(out,"Hexven module states");}}catch(IOException e){}
    }
    private static Text ui(String s){return Text.literal(s).setStyle(SANS);}
    private void drawSlider(DrawContext c, int x, int y, int w, Setting s) {
        float pct = s.getProgress();
        c.fill(x, y, x + w, y + 3, BORDER);
        c.fill(x, y, x + (int)(w * pct), y + 3, CYAN);
        int hx = x + (int)(w * pct);
        c.fill(hx - 4, y - 3, hx + 4, y + 6, WHITE);
    }
    @Override public void render(DrawContext c,int mouseX,int mouseY,float delta){
        super.render(c,mouseX,mouseY,delta);
        long now=System.currentTimeMillis();if(openedAt<0L)openedAt=now;
        double[] m=logicalMouse(mouseX,mouseY,now);int ux=(int)m[0],uy=(int)m[1];float scale=currentScale(now);
        int pw=Math.max(240,Math.min(WINDOW_MAX_W,width-32)),ph=Math.max(180,Math.min(WINDOW_MAX_H,height-32));
        int cx=width/2,cy=height/2,left=cx-pw/2,top=cy-ph/2,right=left+pw,bottom=top+ph;
        cachedLeft=left;cachedTop=top;cachedWindowW=pw;cachedWindowH=ph;
        c.getMatrices().pushMatrix();
        try{
            c.getMatrices().translate(cx,cy);c.getMatrices().scale(scale,scale);c.getMatrices().translate(-cx,-cy);
            c.fill(left,top,right,bottom,WINDOW);
            c.fill(left,top,right,top+1,BORDER);c.fill(left,top,left+1,bottom,BORDER);
            c.fill(right-1,top,right,bottom,BORDER);c.fill(left,bottom-1,right,bottom,BORDER);
            int sw=SIDEBAR_W;
            c.fill(left+1,top+1,left+sw,bottom-1,SIDEBAR);c.fill(left+sw,top+1,left+sw+1,bottom-1,BORDER);
            c.fill(left+13,top+15,left+16,top+34,CYAN);
            c.drawText(textRenderer,ui("hexven"),left+23,top+14,WHITE,false);
            c.drawText(textRenderer,ui("CLIENT  /  0.1.0"),left+23,top+28,MUTED,false);
            c.fill(left+12,top+48,left+sw-12,top+49,BORDER);
            int ny=top+62;
            for(String cat:ModuleRegistry.categories()){
                boolean sel=cat.equals(selectedCategory),hov=ux>=left+10&&ux<=left+sw-10&&uy>=ny-4&&uy<=ny+20;
                if(sel){c.fill(left+10,ny-4,left+sw-10,ny+20,SURFACE_HOVER);c.fill(left+10,ny-4,left+12,ny+20,CYAN);}
                else if(hov)c.fill(left+10,ny-4,left+sw-10,ny+20,SURFACE);
                c.drawText(textRenderer,ui(cat),left+20,ny+3,sel?CYAN:(hov?WHITE:MUTED),false);ny+=29;
            }
            c.fill(left+12,bottom-34,left+sw-12,bottom-33,BORDER);
            c.drawText(textRenderer,ui("RIGHT SHIFT"),left+15,bottom-24,MUTED,false);
            c.drawText(textRenderer,ui("TOGGLE UI"),left+15,bottom-13,MUTED,false);
            int x=left+sw+PAD,rr=right-15;List<SkywareModule> mods=ModuleRegistry.byCategory(selectedCategory);
            c.drawText(textRenderer,ui(selectedCategory.toUpperCase()),x,top+16,CYAN,false);
            c.drawText(textRenderer,ui("MODULES  /  "+mods.size()),x,top+30,MUTED,false);
            c.fill(x,top+44,rr,top+45,BORDER);
            int listTop=top+57,listBottom=bottom-30;cachedListTop=listTop;cachedListBottom=listBottom;
            int y=listTop-scrollOffset;c.enableScissor(x,listTop,rr,listBottom);
            int contentHeight=0;
            for(SkywareModule mod:mods){
                int h=28+mod.settings.size()*18;if(mod.settings.isEmpty())h=24;
                boolean active=mod.isEnabled(),hov=ux>=x&&ux<=rr&&uy>=y&&uy<=y+h&&uy>=listTop&&uy<=listBottom;
                c.fill(x,y,rr,y+h,hov?SURFACE_HOVER:SURFACE);c.fill(x,y,x+1,y+h,active?CYAN:BORDER);
                c.drawText(textRenderer,ui(mod.name),x+10,y+7,WHITE,false);
                int tx=rr-32,ty=y+6;c.fill(tx,ty,tx+24,ty+12,active?0xFF16485A:0xFF263345);
                int kx=active?tx+13:tx+2;c.fill(kx,ty+2,kx+9,ty+10,active?CYAN:0xFF8796A8);
                int sy=y+26;
                for(Setting s:mod.settings){
                    c.drawText(textRenderer,ui(s.label),x+10,sy,MUTED,false);
                    String val=s.displayValue();int vw=textRenderer.getWidth(val);
                    c.drawText(textRenderer,ui(val),rr-10-vw,sy,WHITE,false);
                    if(s.type==Setting.Type.BOOL){
                        int bw=10,bh=10;
                        int bx=rr-10-vw-bw-8;
                        boolean on=s.getBool();
                        c.fill(bx,sy-1,bx+bw,sy-1+bh,on?0xFF16485A:BORDER);
                        if(on)c.fill(bx+1,sy,bx+bw-1,sy+bh-2,CYAN);
                    } else {
                        int trackW=120;
                        int trackX=rr-10-vw-trackW-10;
                        drawSlider(c,trackX,sy+4,trackW,s);
                    }
                    sy+=18;
                }
                y+=h+8;contentHeight=y-listTop;
            }
            c.disableScissor();cachedContentHeight=contentHeight;
            c.drawText(textRenderer,ui("HEXVEN  /  MODULE SETTINGS"),x,bottom-17,MUTED,false);
        }finally{c.getMatrices().popMatrix();}
        if(closingAt>=0L&&now-closingAt>=CLOSE_MS)MinecraftClient.getInstance().setScreen(null);
    }
    @Override public void renderBackground(DrawContext c,int mx,int my,float d){c.fill(0,0,width,height,BACKDROP);}
    @Override public boolean shouldCloseOnEsc(){return false;}
    @Override public boolean mouseScrolled(double mx,double my,double h,double v){
        if(cachedContentHeight<=0)return false;
        int visible=Math.max(1,cachedListBottom-cachedListTop);
        int maxScroll=Math.max(0,cachedContentHeight-visible);
        if(maxScroll<=0)return false;
        scrollOffset=(int)Math.max(0,Math.min(maxScroll,scrollOffset+v*16));
        return true;
    }
    @Override public boolean mouseClicked(Click click,boolean doubled){
        double mouseX=click.x(),mouseY=click.y();int button=click.button();
        if(closingAt>=0L)return super.mouseClicked(click,doubled);
        long now=System.currentTimeMillis();double[] m=logicalMouse(mouseX,mouseY,now);double ux=m[0],uy=m[1];
        if(ux<cachedLeft||ux>cachedLeft+cachedWindowW||uy<cachedTop||uy>cachedTop+cachedWindowH){requestClose();return true;}
        int ny=cachedTop+62;
        for(String cat:ModuleRegistry.categories()){
            if(ux>=cachedLeft+10&&ux<=cachedLeft+SIDEBAR_W-10&&uy>=ny-4&&uy<=ny+20){selectedCategory=cat;scrollOffset=0;return true;}
            ny+=29;
        }
        if(button!=0)return super.mouseClicked(click,doubled);
        int x=cachedLeft+SIDEBAR_W+PAD,rr=cachedLeft+cachedWindowW-15,y=cachedListTop-scrollOffset;
        for(SkywareModule mod:ModuleRegistry.byCategory(selectedCategory)){
            int h=28+mod.settings.size()*18;if(mod.settings.isEmpty())h=24;
            if(ux>=x&&ux<=rr&&uy>=y&&uy<=y+h&&uy>=cachedListTop&&uy<=cachedListBottom){
                int sy=y+26;
                for(Setting s:mod.settings){
                    String val=s.displayValue();int vw=textRenderer.getWidth(val);
                    if(s.type==Setting.Type.BOOL){
                        int bx=rr-10-vw-18;
                        if(hit(ux,uy,bx,sy-4,20,14)){s.setBool(!s.getBool());saveStates();return true;}
                    } else {
                        int trackW=120;
                        int trackX=rr-10-vw-trackW-10;
                        if(hit(ux,uy,trackX,sy-2,trackW,14)){
                            draggingSetting=s; draggingTrackX=trackX; draggingTrackW=trackW;
                            s.setFromProgress((float)((ux-trackX)/trackW));
                            saveStates();
                            return true;
                        }
                    }
                    sy+=18;
                }
                int tx=rr-32,ty=y+6;
                if(hit(ux,uy,tx,ty,24,12)||hit(ux,uy,x,y,rr-x,20)){mod.toggle();saveStates();return true;}
            }
            y+=h+8;
        }
        return super.mouseClicked(click,doubled);
    }
    @Override public boolean mouseDragged(Click click,double dx,double dy){
        if(draggingSetting!=null){
            long now=System.currentTimeMillis();
            double[] m=logicalMouse(click.x(),click.y(),now);
            draggingSetting.setFromProgress((float)((m[0]-draggingTrackX)/draggingTrackW));
            saveStates();
            return true;
        }
        return super.mouseDragged(click,dx,dy);
    }
    @Override public boolean mouseReleased(Click click){
        if(draggingSetting!=null){draggingSetting=null;return true;}
        return super.mouseReleased(click);
    }
    private static boolean hit(double ux,double uy,int x,int y,int w,int h){return ux>=x&&ux<=x+w&&uy>=y&&uy<=y+h;}
    @Override public boolean keyPressed(KeyInput input){
        int keyCode=input.key();
        if(keyCode==GLFW.GLFW_KEY_ESCAPE||keyCode==GLFW.GLFW_KEY_RIGHT_SHIFT){requestClose();return true;}
        return super.keyPressed(input);
    }
    @Override public boolean shouldPause(){return false;}
}
FILE

cat > README.md <<'FILE'
# Hexven

Modular Minecraft client — 15 combat + 15 render modules.

## Target
Minecraft 1.21.11 · Fabric Loader 0.19.5 · Fabric API 0.141.6+1.21.11 · Java 21 · Gradle 8.10.2 · Loom 1.14

## Build
Run `gradle build` to compile the client.

## Notes
- Sliders replace +/- buttons in the ClickGUI
- Uniform sans-serif font (minecraft:uniform) replaces Mojangles
- Chance modifier on KillAura, Aimbot, Triggerbot, Reach, Velocity, Criticals
- Triggerbot: crosshair-gated, randomized CPS, wall check, swing check
- AutoClicker: calls doAttack() / interactBlock() directly, not key.setPressed
FILE

echo "[hexven] generated. build with: gradle build"
