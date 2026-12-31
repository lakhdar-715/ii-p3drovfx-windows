pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common.functions

Singleton {
    id: root
    property string filePath: Directories.shellConfigPath
    property alias options: configOptionsJsonAdapter
    property bool ready: false
    property string configHealthState: "ok"
    property list<string> configHealthKeys: []
    property int readWriteDelay: 50 // milliseconds
    property bool blockWrites: false

    function setNestedValue(nestedKey, value) {
        let keys = nestedKey.split(".");
        let obj = root.options;
        let parents = [obj];

        // Traverse and collect parent objects
        for (let i = 0; i < keys.length - 1; ++i) {
            if (!obj[keys[i]] || typeof obj[keys[i]] !== "object") {
                obj[keys[i]] = {};
            }
            obj = obj[keys[i]];
            parents.push(obj);
        }

        // Convert value to correct type using JSON.parse when safe
        let convertedValue = value;
        if (typeof value === "string") {
            let trimmed = value.trim();
            if (trimmed === "true" || trimmed === "false" || !isNaN(Number(trimmed))) {
                try {
                    convertedValue = JSON.parse(trimmed);
                } catch (e) {
                    convertedValue = value;
                }
            }
        }

        obj[keys[keys.length - 1]] = convertedValue;
    }

    Timer {
        id: fileReloadTimer
        interval: root.readWriteDelay
        repeat: false
        onTriggered: {
            configFileView.reload()
        }
    }

    Timer {
        id: fileWriteTimer
        interval: root.readWriteDelay
        repeat: false
        onTriggered: {
            configFileView.writeAdapter()
        }
    }

    FileView {
        id: configFileView
        path: root.filePath
        watchChanges: true
        blockWrites: root.blockWrites
        onFileChanged: fileReloadTimer.restart()
        onAdapterUpdated: fileWriteTimer.restart()
        onLoaded: root.ready = true
        onLoadFailed: error => {
            if (error == FileViewError.FileNotFound) {
                writeAdapter();
            }
        }

        JsonAdapter {
            id: configOptionsJsonAdapter

            property string panelFamily: "ii" // "ii", "waffle"

            property JsonObject policies: JsonObject {
                property int ai: 1 // 0: No | 1: Yes | 2: Local
                property int weeb: 1 // 0: No | 1: Open | 2: Closet
                property bool spicyAgeConfirmed: false
                property int wallpapers: 0 // 0: No | 1: Yes
                property int translator: 1 // 0: No | 1: Default (illogical-impulse) | 2: Expressive (reworked)
                property int player: 0 // 0: No | 1: Yes
                property int phone: 1 // 0: No | 1: Yes — Phone tab (future KDE Connect + scrcpy external)
                property int anki: 0 // 0: No | 1: Yes — Anki tab (scripts/anki, installs its engine on first use)
            }

            property JsonObject ai: JsonObject {
                property string systemPrompt: "## Style\n- Use casual tone, don't be formal!\n- Always be brief and to the point, unless asked otherwise\n- Don't repeat the user's question\n- Be approachable: Avoid using overly complicated, domain-specific terms and provide analogies when asked to explain a concept\n\n## Context (ignore when irrelevant)\n- You are a helpful and inspiring sidebar assistant on a {DISTRO} Linux system\n- Desktop environment: {DE}\n- Current date & time: {DATETIME}\n- Focused app: {WINDOWCLASS}\n\n## Presentation\n- Use Markdown features in your response: \n  - **Bold** text to **highlight keywords** in your response\n  - **Split long information into small sections** with h2 headers and a relevant emoji at the start of it (for example `## 🐧 Linux`). Bullet points are preferred over long paragraphs, unless you're offering writing support or instructed otherwise by the user.\n- Asked to compare different options? You should firstly use a table to compare the main aspects, then elaborate or include relevant comments from online forums *after* the table. Make sure to provide a final recommendation for the user's use case!\n- Use LaTeX formatting for mathematical and scientific notations whenever appropriate. Enclose all LaTeX '$$' delimiters. NEVER generate LaTeX code in a latex block unless the user explicitly asks for it. DO NOT use LaTeX for regular documents (resumes, letters, essays, CVs, etc.).\n\nThanks!\n"
                property string tool: "functions" // search, functions, or none
                property string vllmEndpoint: "http://localhost:8000"
                property list<var> extraModels: [
                    {
                        "api_format": "openai", // Most of the time you want "openai". Use "gemini" for Google's models
                        "description": "This is a custom model. Edit the config to add more! | Anyway, this is DeepSeek R1 Distill LLaMA 70B",
                        "endpoint": "https://openrouter.ai/api/v1/chat/completions",
                        "homepage": "https://openrouter.ai/deepseek/deepseek-r1-distill-llama-70b:free", // Not mandatory
                        "icon": "spark-symbolic", // Not mandatory
                        "key_get_link": "https://openrouter.ai/settings/keys", // Not mandatory
                        "key_id": "openrouter",
                        "model": "deepseek/deepseek-r1-distill-llama-70b:free",
                        "name": "Custom: DS R1 Dstl. LLaMA 70B",
                        "requires_key": true
                    }
                ]
                property JsonObject claudePanel: JsonObject {
                    property bool enable: false
                }
                property bool indexAtStartup: true
                property bool autoTitle: true
                property bool ephemeralInterfaceMessages: false
                property JsonObject tools: JsonObject {
                    // What the assistant may reach for: "functions" (settings,
                    // commands, a hop to search), "search" (the provider's own
                    // web search) or "none".
                    property string mode: "functions"
                    // Locally served models advertise no capabilities, so tools
                    // stay off for them until the user says their models can
                    // handle function calling.
                    property bool localModels: false
                    // Permission per tool, by tool id. A tool named in neither
                    // list asks before it runs, which is the default for
                    // anything that writes.
                    // Reading is allowed outright; anything that writes or runs
                    // still asks. Searching and fetching a page only read.
                    property list<string> alwaysAllow: ["settings_search", "settings_get", "switch_to_search_mode", "web_search", "fetch_url"]
                    property list<string> alwaysDeny: []
                    // Show every proposed settings change next to its current
                    // value before writing any of them.
                    property bool reviewConfigChanges: true
                    // When enabled, choices made in the tools panel stay with
                    // the open conversation instead of becoming a global
                    // standing permission for every future chat.
                    property bool scopePerConversation: false
                    // How many tool calls the log remembers. 0 keeps none.
                    property int logSize: 50
                    // A local-only policy is about reducing what the assistant
                    // can reach, not only about the network, so shell commands
                    // stay off under it. Set true to disagree.
                    property bool allowShellInLocalPolicy: false
                }
                property int maxOutputTokens: 0
                property bool showTokensPerSecond: false
                property bool showOpenRouterSessionCost: false
                property int connectTimeout: 15
                property int requestTimeout: 300
                property int maxRetries: 2
                property int maxAttachmentMib: 8
                property int maxAttachments: 6
                property JsonObject context: JsonObject {
                    property bool manage: true
                    property bool summarise: true
                    // Room kept for the answer itself.
                    property int reserveTokens: 4096
                }
                property bool extractDocuments: true
                property JsonObject files: JsonObject {
                    property list<string> roots: []
                }
                property JsonObject vision: JsonObject {
                    property bool ocrEnabled: true
                }
                property JsonObject voice: JsonObject {
                    // Turning speech into a draft the user still has to send.
                    // Off by default: nothing installs a transcription
                    // backend automatically, so a fresh install would
                    // otherwise show a microphone button that can only ever
                    // land on "error" until the user follows the Settings
                    // guide and turns this on themselves.
                    property bool enabled: false
                }
                property JsonObject rag: JsonObject {
                    property bool enabled: false
                    // An Ollama model id, chosen from the ones detected as
                    // embedding-capable. Empty until the user picks one.
                    property string embeddingModel: ""
                    // {id, name, path}. The index files themselves live
                    // outside config.json, under Directories.state.
                    property list<var> collections: []
                }
                property JsonObject notify: JsonObject {
                    property bool whenDone: true
                    property bool onlyWhenAway: true
                    // An answer that came back before this many seconds is one
                    // the user almost certainly waited for.
                    property int minimumSeconds: 4
                }
                property JsonObject memory: JsonObject {
                    property bool enabled: true
                    property int limit: 40
                }
                property JsonObject sessions: JsonObject {
                    property int retentionDays: 30
                }
                property list<var> projects: []
                property list<var> personas: []
                property list<var> customModels: []
            }

            property JsonObject appearance: JsonObject {
                property string visualStyle: "ii"
                property string visualStyleApplied: "ii"
                property JsonObject sekaipop: JsonObject {
                    property string theme: "mint"
                }
                property int visualStylePresetVersion: 0
                property string visualStyleKept: ""
                property string settingsLayout: "ii"
                property string uiBackground: "themed"
                property bool extraBackgroundTint: true
                property int fakeScreenRounding: 2 // 0: None | 1: Always | 2: When not fullscreen
                property JsonObject fonts: JsonObject {
                    property string main: "Google Sans Flex"
                    property string numbers: "Google Sans Flex"
                    property string title: "Google Sans Flex"
                    property string iconNerd: "JetBrainsMono NF"
                    property string monospace: "JetBrainsMono NF"
                    property string reading: "Readex Pro"
                    property string expressive: "Space Grotesk"
                    property bool roundnessFull: false
                    property bool enableCustom: false
                }
                property JsonObject transparency: JsonObject {
                    property bool enable: false
                    property bool automatic: true
                    property real backgroundTransparency: 0.11
                    property real contentTransparency: 0.57
                    property bool popups: false
                }
                property JsonObject wallpaperTheming: JsonObject {
                    property bool enableAppsAndShell: true
                    property bool enableQtApps: true
                    property bool enableTerminal: true
                    property bool enableAppTemplates: false
                    property bool enableVscode: false
                    property bool enableLazygit: false
                    property bool enableVesktop: false
                    property bool enableMpv: false
                    property JsonObject terminalGenerationProps: JsonObject {
                        property real harmony: 0.6
                        property real harmonizeThreshold: 100
                        property real termFgBoost: 0.35
                        property bool forceDarkMode: false
                    }
                    property bool autoRestartQuickshell: false
                }
                property JsonObject palette: JsonObject {
                    property string type: "auto" // Allowed: auto, scheme-content, scheme-expressive, scheme-fidelity, scheme-fruit-salad, scheme-intense, scheme-monochrome, scheme-neutral, scheme-rainbow, scheme-tonal-spot, scheme-vibrant
                    property int sourceColorIndex: 0 // 0-4
                    property real contrast: 0.0 // -1.0 to 1.0
                    property string prefer: "" // "", darkness, lightness, saturation, less-saturation, value, closest-to-fallback
                    property string accentColor: ""
                    property string namedScheme: ""
                    property string namedSchemePrimary: ""
                    property string namedSchemeSecondary: ""
                    property JsonObject overrides: JsonObject {
                        property JsonObject dark: JsonObject {
                            property string primary: ""
                            property string secondary: ""
                            property string tertiary: ""
                            property string surface: ""
                        }
                        property JsonObject light: JsonObject {
                            property string primary: ""
                            property string secondary: ""
                            property string tertiary: ""
                            property string surface: ""
                        }
                    }
                }
                property JsonObject autoTheme: JsonObject {
                    property string mode: "off"
                    property string scheduleLightTime: "07:00"
                    property string scheduleDarkTime: "19:00"
                }
                property int wrappedFrameThickness: 6
                property bool sharpMode: false
                property string globalRounding: "large" // Legacy — migrated to roundingValue via onLoaded
                property int roundingValue: 28 // -1 = not yet migrated, 0-48 = active slider value (default 24 after migration)
                property int defaultBorderRadius: 18
                property bool toggleWindowRounding: true // Changes Hyprland window rounding to 0 if sharpMode is true
                property real iconTintPercentage: 0.6
                property int blurSize: 10
                property JsonObject liquidGlass: JsonObject {
                    property bool enable: false
                    property real frost: 0.25
                    property real refraction: 3.20
                    property real depth: 0.90
                    property real dispersion: 0.15
                    property real splay: 0.35
                    property real edgeLight: 0.5
                    property bool applyToShellApps: true
                    property list<string> windowClasses: []
                }
                property JsonObject blur: JsonObject {
                    // Compositor blur for windows and shell surfaces: "live" blurs what
                    // is behind, "xray" only the cached wallpaper (cheap), "off" none.
                    property string mode: "live"
                    // Every app window opaque, over the per-app opacity rules.
                    property bool opaqueWindows: false
                    // Blur behind translucent app windows and the scratchpad backdrop.
                    property bool appWindows: true
                    property bool advancedOptions: false
                    property int passes: 3
                    property real noise: 0.05
                    property real contrast: 0.89
                    property real brightness: 1.0
                    property real vibrancy: 0.2
                    property real vibrancyDarkness: 0.2
                    property bool ignoreOpacity: true
                    property bool newOptimizations: true
                    property bool xray: false
                    property bool special: false
                    property bool popups: false
                    property real popupsIgnoreAlpha: 0.6
                    property bool inputMethods: true
                    property real inputMethodsIgnoreAlpha: 0.8
                }
                property int borderWidth: 1
                property int gapsIn: 4
                property int gapsOut: 5
                property real ignoreAlpha: 0.5
                property JsonObject icons: JsonObject {
                    property bool enableThemed: false
                    property bool enableShapeMask: false
                    property string shapeMask: "Circle"
                    // ii-icon-pack, installed and reshaped from Settings -> Themed icons (services/IiIconPack.qml)
                    property JsonObject iiPack: JsonObject {
                        property string shape: "circle" // A key from the pack's `iipack.py shapes`
                        property real plateScale: 1.0 // Icon size inside its canvas, 0.6-1.08
                        property real glyphScale: 1.0 // Logo size on the plate, 0.5-1.5
                        property string source: "" // Pack checkout; empty = ~/.local/share/ii-icon-pack
                    }
                }
                property string borderColorType: "primary" // Options: primary, secondary, tertiary, primaryContainer, surface
                property bool borderless: true
                property bool bordersManaged: true // false: the shell never sets border width or colours, the user's Hyprland config decides
                property string iconTheme: "Papirus"
                property list<string> customColorSchemes: []
                property real animationMultiplier: 0.8000000000000001 // 0.25 = fast, 1.0 = default, 2.0 = slow
                property bool colorfulScrollbar: false
                property bool scrollAnimations: false
                property bool scrollFadeMask: false
                property bool settingsPerformanceMode: true
                property int settingsUnloadDelay: 0 // Seconds Settings stays loaded after closing; 0 = unload at once, -1 = never
                property string qrStyle: "pixel" // Allowed: pixel, blob, classic
                property bool qrDecoration: true
                property JsonObject appLaunchAnimation: JsonObject {
                    property bool managed: true // false: the shell never touches Hyprland's animations, custom/general.lua decides
                    property bool enable: true
                    property string style: "scale" // Allowed: scale, slide
                    property string slideDirection: "auto" // Allowed: auto (nearest edge), bottom, top, left, right
                    property int startPercent: 20 // 5 - 90%, unused by slide
                    property real speed: 4.0 // Duration in tenths of a second
                    property string curve: "iiAppOpen"
                }
                property JsonObject openrgb: JsonObject {
                    property bool enable: false
                    property bool applyOnStartup: true
                    property real fadeDuration: 0.5
                    property real interpolationSteps: 100
                    property list<var> devices: []
                }
            }

            property JsonObject audio: JsonObject {
                // Values in %
                property JsonObject protection: JsonObject {
                    // Prevent sudden bangs
                    property bool enable: false
                    property real maxAllowedIncrease: 10
                    property real maxAllowed: 99
                }
            }

            property JsonObject hyprland: JsonObject {
                property JsonObject general: JsonObject {
                    property int borderSize: 1
                    property string layout: "dwindle"
                    property JsonObject borderColor: JsonObject {
                        property bool enable: false
                        property string activeRole: "layer0Border"
                        property string inactiveRole: "layer0Border"
                        property real activeOpacity: 0.47
                        property real inactiveOpacity: 0.2
                    }
                }
                property JsonObject autostartApps: JsonObject {
                    property bool enable: false
                    property list<var> apps: []
                }
                property string defaultHyprlandLayout: "default" // Options: dwindle, monocle, master // It's best to not use scrolling
                property bool advancedSettings: false
                property JsonObject layout: JsonObject {
                    property JsonObject scrolling: JsonObject {
                        property JsonObject workspace: JsonObject {
                            // Options: merge, none
                            // merge: stacked windows in one column share one split icon.
                            // none (default; "Do not merge" in GUI): one normal
                            // icon per window, as before column merging.
                            property string columnIcons: "none"
                        }
                    }
                }
            }

            property JsonObject apps: JsonObject {
                property string bluetooth: "kcmshell6 kcm_bluetooth"
                property string changePassword: "kitty -1 --hold=yes fish -i -c 'passwd'"
                property string network: "kcmshell6 kcm_networkmanagement"
                property string manageUser: "kcmshell6 kcm_users"
                property string networkEthernet: "kcmshell6 kcm_networkmanagement"
                property string taskManager: "plasma-systemmonitor --page-name Processes"
                property string terminal: "kitty -1" // This is only for shell actions
                property string update: "kitty -1 --hold=yes fish -i -c 'pkexec pacman -Syu'"
                property string volumeMixer: `~/.config/hypr/hyprland/scripts/launch_first_available.sh "pavucontrol-qt" "pavucontrol"`
                property string editor: "zeditor" // The desktop icon menu's "Open in", given the path
            }

            property JsonObject profile: JsonObject {
                property string displayName: ""
                property bool hideHostname: false
                property string descriptionText: "::distro::"
                property string avatarPath: ""
                property string avatarPicture: ""
                property bool onlinePresets: false
                property bool uploadGuideSeen: false
            }

            property JsonObject settings: JsonObject {
                property string style: "default"
                property real borderSize: 1
                property real animationSpeed: 1
                property string borderColor: "layer0Border"
                property list<string> collapsedSections: []
                property bool keepOpen: false
            }

            property JsonObject background: JsonObject {
                property bool widgetsLocked: false
                property string lockWall: ""
                property JsonObject collage: JsonObject {
                    property bool enable: false
                    property int gap: 30
                    property int margin: 30
                    property int radius: 30
                    property int primaryId: 1
                    property int nextId: 2
                    property string tree: "{\"t\":\"leaf\",\"id\":1,\"img\":\"\"}"
                }
                property bool lockScreenImageSupported: true
                property bool showGrid: true
                property bool showBlur: false
                property real blurRadius: 32
                property string splitRatio: "100" // 25 50 100
                property string splitSide: "left"
                property bool showSnapLines: true
                property JsonObject widgets: JsonObject {
                    property bool blurWidgets: false
                    property real blurRadius: 32
                    property bool shadow: true
                    property list<string> menuHidden: []
                    property JsonObject clock: JsonObject {
                        property bool enable: true
                        property bool showOnlyWhenLocked: false
                        property string placementStrategy: "leastBusy" // "free", "leastBusy", "mostBusy"
                        property real x: 100
                        property real y: 100
                        property real z: 0
                        property string style: "cookie"        // Options: "cookie", "digital", "pixel", "bigDate"
                        property string color: ""
                        property string styleLocked: "cookie"  // Options: "cookie", "digital", "bigDate"
                        property JsonObject cookie: JsonObject {
                            property bool aiStyling: false
                            property int sides: 14
                            property string dialNumberStyle: "full"   // Options: "dots" , "numbers", "full" , "none"
                            property string hourHandStyle: "fill"     // Options: "classic", "fill", "hollow", "hide"
                            property string minuteHandStyle: "medium" // Options "classic", "thin", "medium", "bold", "hide"
                            property string secondHandStyle: "dot"    // Options: "dot", "line", "classic", "hide"
                            property string dateStyle: "bubble"       // Options: "border", "rect", "bubble" , "hide"
                            property bool timeIndicators: true
                            property bool hourMarks: false
                            property bool dateInClock: true
                            property bool constantlyRotate: false
                            property bool useSineCookie: false
                        }
                        property JsonObject digital: JsonObject {
                            property bool adaptiveAlignment: true
                            property bool showDate: true
                            property bool animateChange: true
                            property bool vertical: false
                            property JsonObject font: JsonObject {
                                property string family: "Google Sans Flex"
                                property real weight: 350
                                property real width: 100
                                property real size: 90
                                property real roundness: 0
                            }
                        }
                        property JsonObject pixel: JsonObject {
                            property string orientation: "vertical"
                        }
                        property JsonObject quote: JsonObject {
                            property bool enable: false
                            property string text: ""
                            property bool followClock: false
                        }
                    }
                    property JsonObject weather: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string sizeMode: "1x3"
                        property bool expanded: false
                        property string style: "default" // default, expressive
                        property string backgroundShape: "Cookie9Sided"
                        property bool expressiveColors: false
                    }
                    property JsonObject resources: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 220
                        property real y: 100
                        property real z: 0
                        property bool vertical: false
                    }
                    property JsonObject calendar: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string sizeMode: "2x2"
                    }
                    property JsonObject customText: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 300
                        property real z: 0
                        property string content: "Hello world"
                        property string fontFamily: "Caveat"
                        property int fontSize: 72
                        property string color: ""
                        property string alignment: "center"
                        property bool shadow: true
                    }
                    property JsonObject customImage: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string path: ""
                        property string shape: "Cookie4Sided"
                        property real size: 200
                    }
                    property JsonObject imageCard: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string path: ""
                        property string sizeMode: "1x2"
                    }
                    property JsonObject images: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                    }
                    property JsonObject sticker: JsonObject {
                        property bool enable: false
                        property list<var> items: []
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string path: ""
                        property real size: 200
                        property real rotation: 0
                        property string outlineColor: "#ffffff"
                        property real outlineWidth: 8
                    }
                    property JsonObject media: JsonObject {
                        property bool enable: false
                        property bool showControls: true
                        property bool showLyrics: false
                        property bool showTitles: true
                        property string backgroundShape: "Cookie4Sided"
                        property string placementStrategy: "free"
                        property real x: 800
                        property real y: 500
                        property real z: 0
                        property string sizeMode: "1x3"
                        property string style: "circular" // circular, expressive
                        property bool useAlbumColors: true
                        property bool hideAllButtons: false
                        property bool showPreviousToggle: true
                        property bool tintArtCover: false
                        property bool rotateAlbumArt: true
                        property bool showTimeInfo: true
                        property bool showArtist: true
                        property bool showProgressSlider: true
                        property bool dynamicAlbumColors: false
                        property JsonObject glow: JsonObject {
                            property bool enable: true
                            property real brightness: 10
                        }
                        property JsonObject visualizer: JsonObject {
                            property bool enable: false
                            property real opacity: 0.15
                            property int smoothing: 2
                            property int blur: 1
                        }
                    }
                    property JsonObject notes: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                    }
                    property JsonObject quote: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property bool expressiveColors: false
                        property string quoteText: ""
                        property real fontSize: 16
                    }
                    property JsonObject greeting: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string name: ""
                    }
                    property JsonObject timers: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property bool vertical: false
                    }
                    property JsonObject todo: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                    }
                    property JsonObject userCard: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string sizeMode: "2x2"
                    }
                    property JsonObject visualizer: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 0
                        property real y: 0
                        property real z: -1000
                        property string style: "bars"
                        property string colorSource: "theme"
                        property real sensitivity: 1
                        property int height: 260
                        property int ringSize: 380
                    }
                    property JsonObject worldClock: JsonObject {
                        property bool enable: false
                        property list<string> timezones: ["Australia/Sydney", "Asia/Tokyo", "Europe/London", "America/New_York"]
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property real z: 0
                        property string sizeMode: "2x2"
                        property bool vertical: false
                        property int clockCount: 4
                    }
                    property int gridStep: 10
                    property string colorScheme: "default"
                    property bool tintOpacityEnabled: false
                    property real tintOpacity: 0.55
                    property bool lightweightPreviews: true
                    property bool showOnlyOnSingleMonitor: false
                    property string targetMonitor: ""
                    property JsonObject clock_cookie: JsonObject {
                        property bool enable: false
                        property bool disableAnimationOnLock: false
                        property string placementStrategy: "free"
                        property real x: 1518.98
                        property real y: 168.8
                        property bool aiStyling: false
                        property string aiStylingModel: "gemini"
                        property int sides: 14
                        property string backgroundStyle: "cookie"
                        property string backgroundShape: "Arch"
                        property string dialNumberStyle: "full"
                        property string hourHandStyle: "fill"
                        property string minuteHandStyle: "medium"
                        property string secondHandStyle: "dot"
                        property string dateStyle: "bubble"
                        property bool timeIndicators: true
                        property bool hourMarks: false
                        property bool dateInClock: true
                        property bool constantlyRotate: false
                        property bool quoteEnable: false
                        property string quoteText: ""
                    }
                    property JsonObject clock_expressive_card: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject clock_flex: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useAltColors: true
                    }
                    property JsonObject clock_digital: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool adaptiveAlignment: true
                        property bool showDate: true
                        property bool animateChange: true
                        property bool vertical: false
                        property real lineSpacing: 0
                        property bool colorful: false
                        property bool showColon: true
                        property JsonObject font: JsonObject {
                            property real weight: 350
                            property real width: 100
                            property real size: 90
                            property real roundness: 0
                        }
                        property bool quoteEnable: false
                        property string quoteText: ""
                    }
                    property JsonObject clock_nagasaki: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool monochrome: false
                    }
                    property JsonObject clock_word: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int size: 240
                        property string backgroundStyle: "shape"
                        property string backgroundShape: "Circle"
                    }
                    property JsonObject clock_dial: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool showTicks: true
                        property bool showMinuteHand: true
                        property bool enableShadows: false
                        property bool enableInnerShadow: false
                        property string hourHandStyle: "fill"
                        property string minuteHandStyle: "medium"
                        property bool showSecondHand: false
                        property string secondHandStyle: "dot"
                        property bool showNumberRing: false
                        property bool expressiveColors: false
                    }
                    property JsonObject nagasaki_text: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int size: 200
                    }
                    property JsonObject clock_hori: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useAltColors: false
                    }
                    property JsonObject clock_ios: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool showDate: true
                        property real dateSpacing: -8
                        property string clockFontVariant: "bold"
                        property string dateFontVariant: "medium"
                    }
                    property JsonObject clock_ios_tile: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showTicks: true
                    }
                    property JsonObject clock_ios_analog: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showSeconds: true
                        property bool showDial: true
                    }
                    property JsonObject clock_california: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showSeconds: true
                        property bool showDate: true
                    }
                    property JsonObject clock_nothing: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool use24h: true
                        property bool showAmPmChip: true
                        property bool showTopLabel: true
                        property bool showDate: true
                        property bool useAccentColor: false
                    }
                    property JsonObject nothing_wheel_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject circular_media: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 249.21
                        property real y: 612.92
                        property bool useAlbumColors: true
                        property bool enableGlassReflection: true
                        property bool enableShadows: false
                        property bool showPrevButton: true
                        property bool showNextButton: true
                        property bool showDevicePill: true
                        property string progressShape: "Cookie9Sided"
                        property int widgetSize: 100
                    }
                    property JsonObject wearos_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property bool useAlbumColors: true
                        property bool enableGlassReflection: true
                        property bool showDistroLogo: true
                        property bool showSunsetComplication: true
                        property bool showDigitalTimePill: true
                        property bool showBatteryPill: true
                        property bool showHourSubDial: true
                        property bool showBedtimeIcon: true
                        property bool showKdeConnect: true
                        property bool showDateComplication: true
                        property bool showMinuteHand: true
                        property bool showOuterNumbers: true
                        property bool showInnerNumbers: true
                        property bool showBezelRing: true
                        property bool enableShadows: false
                        property int widgetSize: 100
                    }
                    property JsonObject wearos_arc_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property bool blackBackground: false
                        property bool enableGlassReflection: true
                        property bool enableBackgroundPattern: true
                        property string leftComplication: "weather"
                        property string rightComplication: "battery"
                        property string bottomComplication: "calendar"
                        property bool enableShadows: false
                    }
                    property JsonObject concentric_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string dialStyle: "concentric"
                        property string frameStyle: "none"
                        property bool boldFont: false
                        property bool use24h: true
                        property bool showHourText: true
                        property string hourHandStyle: "hide"
                        property string minuteHandStyle: "hide"
                        property string secondHandStyle: "hide"
                        property bool showHourMarks: false
                        property string minuteStyle: "pill_horizontal"
                        property bool showArc24h: false
                        property bool showHourSubDial: false
                        property bool showSunsetDial: false
                        property string bottomSubDialContent: "weather_temp"
                        property bool showMinuteDot: false
                        property bool quoteEnable: false
                        property string quoteText: ""
                        property int minutePillLeftMargin: 67
                        property int subdialMarginOffset: 5
                        property int dialMarginOffset: 3
                        property int hourPixelSize: 30
                        property int hourFontWeight: 600
                        property int hourFontWidth: 85
                        property int hourFontRound: 100
                        property bool useBlackBg: false
                        property bool enableGlassReflection: false
                        property bool enableShadows: false
                    }
                    property JsonObject month_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property bool showMonthRing: true
                        property bool showDayRing: true
                        property bool showWeekRing: true
                        property bool showMonthPill: true
                        property bool showDayPill: true
                        property bool showWeekPill: true
                        property bool showTickMarks: true
                        property bool boldFont: true
                        property bool useBlackBg: true
                        property bool enableGlassReflection: false
                        property string hourHandStyle: "fill"
                        property string minuteHandStyle: "medium"
                        property string secondHandStyle: "line"
                    }
                    property JsonObject scallop_dot_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property bool boldFont: true
                        property bool useBlackBg: false
                        property bool enableGlassReflection: false
                        property bool showHourHand: true
                        property bool showMinuteBubble: true
                        property bool showDots: true
                    }
                    property JsonObject scallop_number_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property bool boldFont: true
                        property bool useBlackBg: false
                        property bool enableGlassReflection: false
                        property bool showHourHand: true
                        property bool showMinuteBubble: true
                        property bool showDots: true
                    }
                    property JsonObject circle_pointer_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property bool boldFont: true
                        property bool useBlackBg: false
                        property bool enableGlassReflection: false
                        property bool showDots: true
                    }
                    property JsonObject triple_ring_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property bool boldFont: true
                        property bool useBlackBg: false
                        property bool enableGlassReflection: false
                    }
                    property JsonObject photo_plain_1x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string imagePath: ""
                    }
                    property JsonObject photo_plain_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string imagePath: ""
                    }
                    property JsonObject photo_plain_1x2: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string imagePath: ""
                    }
                    property JsonObject photo_1x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string backgroundShape: "Cookie9Sided"
                        property string imagePath: ""
                    }
                    property JsonObject android_search_bar: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string aspectRatio: "0.5x2"
                        property string action1: "music_rec"
                        property string action2: "ai_chat"
                        property string action3: "search"
                    }
                    property JsonObject search_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string aspectRatio: "0.5x2"
                        property string action1: "ai_chat"
                        property string action2: "music_rec"
                        property string action3: "search"
                        property string aiLogo: "gemini"
                        property string outerLeftIcon: "spark"
                        property bool useMaterialSymbolForOuterLeftIcon: false
                    }
                    property JsonObject resource_cpu_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string aspectRatio: "2x0.5"
                        property bool showDetails: true
                    }
                    property JsonObject resource_ram_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string aspectRatio: "2x0.5"
                        property bool showDetails: true
                    }
                    property JsonObject resource_disk_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string aspectRatio: "2x0.5"
                        property bool showDetails: true
                    }
                    property JsonObject resource_columns: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string orientation: "horizontal"
                        property list<string> items: ["cpu", "ram", "disk"]
                        property bool showLabels: true
                    }
                    property JsonObject resource_tiles: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string orientation: "horizontal"
                        property list<string> items: ["cpu", "ram", "disk"]
                        property bool showOrnament: true
                        property bool showDetail: true
                    }
                    property JsonObject resource_fill_cards: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property string orientation: "horizontal"
                        property bool enableCpu: true
                        property bool enableRam: true
                        property bool enableDisk: true
                    }
                    property JsonObject clock_hour_shape: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showMinutes: true
                    }
                    property JsonObject clock_bloom: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool filled: false
                    }
                    property JsonObject clock_capsule: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showDate: true
                    }
                    property JsonObject clock_dome: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showDate: true
                    }
                    property JsonObject clock_totem: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showWeek: true
                    }
                    property JsonObject clock_type_weight: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool textShadow: true
                        property bool weightFollowsMinutes: true
                    }
                    property JsonObject clock_type_width: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool textShadow: true
                        property bool widthFollowsHour: true
                        property bool showPartOfDay: true
                    }
                    property JsonObject clock_type_stack: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool textShadow: true
                        property bool heavyTop: true
                    }
                    property JsonObject clock_neural: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useSchemeBackground: false
                        property bool showDate: true
                        property bool showSeconds: false
                    }
                    property JsonObject clock_neural_tall: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useSchemeBackground: false
                        property bool showDate: true
                        property bool showSeconds: false
                    }
                    property JsonObject clock_numeral: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool textShadow: true
                        property bool romanNumerals: false
                        property bool showDate: true
                    }
                    property JsonObject clock_duo: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool textShadow: true
                        property bool wavyRing: true
                        property bool showNumerals: true
                    }
                    property JsonObject grid_card_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                    }
                    property JsonObject at_a_glance: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 100
                        property int widgetSize: 100
                        property int widthCells: 3
                        // Smartspacer model: ordered Targets (pages) and Complications
                        // (chips), each with settings and All/Any requirements.
                        property list<var> targets: [
                            { "id": "t-glance", "type": "glance", "enabled": true, "showOnDesktop": true, "showOnLock": true, "disableSubComplication": false, "requireAll": [], "requireAny": [], "settings": { "hidden": [], "sportsWindowHours": 12 } },
                            { "id": "t-calendar", "type": "calendar", "enabled": true, "showOnDesktop": true, "showOnLock": true, "disableSubComplication": false, "requireAll": [], "requireAny": [], "settings": { "showAllDay": false, "showLocation": true, "showUnconfirmed": true, "preEventMinutes": 60, "postEventMinutes": -1, "dismissedEvents": [] } },
                            { "id": "t-music", "type": "music", "enabled": true, "showOnDesktop": true, "showOnLock": true, "disableSubComplication": false, "requireAll": [], "requireAny": [], "settings": { "showAlbumArt": true, "showWhenPaused": false, "dismissedApps": [] } },
                            { "id": "t-date", "type": "date", "enabled": true, "showOnDesktop": true, "showOnLock": true, "disableSubComplication": false, "requireAll": [], "requireAny": [], "settings": { "dateFormat": "" } }
                        ]
                        property list<var> complications: [
                            { "id": "c-weather", "type": "weather", "enabled": true, "showOnDesktop": true, "showOnLock": true, "requireAll": [], "requireAny": [], "settings": { "showCondition": false } },
                            { "id": "c-alarm", "type": "alarm", "enabled": true, "showOnDesktop": true, "showOnLock": true, "requireAll": [], "requireAny": [], "settings": { "hoursAhead": 12, "includePhone": true } }
                        ]
                        property string layout: "horizontal" // "horizontal" (paged), "vertical" (list)
                        property bool singlePage: false
                        property bool showPageControls: true
                        property string pageControlStyle: "dots" // "dots", "arrows"
                        property bool invisibleControls: false
                        property bool animateChanges: true
                        property bool extraPadding: false
                        property string tintColour: "automatic" // "automatic", "white", "black"
                        property bool materialYouStyle: false
                        property bool textShadow: true
                        property string complicationOnDate: "always" // "always", "weather", "never"
                        property string pinMode: "none" // "none", "position", "target"
                        property int pinPosition: 1
                        property string pinTargetId: ""
                        property string whenUnavailable: "date" // "date", "first", "hide"
                        property string hideSensitive: "none" // "none", "contents", "target"
                        property bool expandedEnabled: true
                        property string expandedOpenMode: "expanded" // "never", "expanded", "always"
                        property bool complicationsFirst: false
                    }
                    property JsonObject weather_forecast: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject weather_card: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject weather_icon: JsonObject {
                        property bool enable: false
                        property string backgroundShape: "Cookie9Sided"
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject weather_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject weather_circle: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject nothing_weather_circle: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject easyeffects_preset_portrait: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject easyeffects_preset_landscape: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject volume_mute_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject wifi_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject bluetooth_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject mic_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject dark_mode_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject screen_record_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject easy_effects_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject nothing_ring_media: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject weather_typography: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject weather_neural: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useSchemeBackground: false
                        property bool showCity: true
                    }
                    property JsonObject weather_neural_square: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useSchemeBackground: false
                        property bool showCity: true
                    }
                    property JsonObject weather_monolith: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_daylight: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_ranges: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_ribbon: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_collage: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_pattern: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_silhouette: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_strip: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_dial: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject wellbeing_screen_ring: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject wellbeing_limits: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject wellbeing_bedtime: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject wellbeing_vitals: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject wellbeing_break: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property int breakEveryMinutes: 50
                    }
                    property JsonObject wellbeing_day: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject people_birthday: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject people_birthdays: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject people_holiday: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject people_countdowns: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        // Legacy: moved once to special-dates.json (services/SpecialDates).
                        property list<var> events: []
                    }
                    property JsonObject people_favorites: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject home_devices: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject github_contributions: JsonObject {
                        property string colorMode: "github" // "github" | "theme"
                        property bool showStats: true
                        property bool showLegend: true
                        property bool showLabels: true
                        property bool highlightToday: true
                    }
                    property JsonObject github_contributions_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject github_contributions_1x2: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                    }
                    property JsonObject weather_hourly: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: true
                    }
                    property JsonObject date: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free" // "free", "leastBusy", "mostBusy"
                        property real x: 100
                        property real y: 100
                        property bool expressiveColors: false
                    }
                    property JsonObject calendar_minimal: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject calendar_grid: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject calendar_agenda: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject calendar_next_event: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject calendar_pill: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject calendar_date_stack: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showShape: true
                        property bool showWeekNumber: true
                    }
                    property JsonObject calendar_neural: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useSchemeBackground: false
                        property bool showEvents: true
                    }
                    property JsonObject calendar_neural_square: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool useSchemeBackground: false
                        property bool showEvents: true
                    }
                    property JsonObject calendar_date_banner: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool italicHeadline: true
                        property bool showNextEvent: true
                    }
                    property JsonObject calendar_week_strip: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showEventDots: true
                        property bool dimPastDays: true
                    }
                    property JsonObject calendar_week_agenda: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property int maxEventsPerDay: 2
                        property bool dimPastDays: true
                    }
                    property JsonObject calendar_month_tall: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showEventDots: true
                        property bool showOtherMonths: false
                    }
                    property JsonObject calendar_date_type: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool heavyFirst: true
                        property bool accentWord: false
                    }
                    property JsonObject calendar_date_shapes: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property string dayShape: "Clover4Leaf"
                        property bool showWeekShapes: true
                    }
                    property JsonObject calendar_upcoming_3days: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject photo: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string imagePath: ""
                        property bool expressiveColors: false
                    }
                    property JsonObject photo_weather_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string imagePath: ""
                        property bool showOverlay: true
                        property bool expressiveColors: false
                    }
                    property JsonObject photo_pill_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string imagePath: ""
                        property bool showOverlay: true
                        property bool expressiveColors: false
                    }
                    property JsonObject photo_minimal_temp_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string imagePath: ""
                        property bool showOverlay: true
                        property bool expressiveColors: false
                    }
                    property JsonObject bluetooth_battery: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject bluetooth_headphone: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool halfSize: true
                        property bool expressiveColors: false
                    }
                    property JsonObject mobile_battery: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject bluetooth_headphone_cookie: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string materialShape: "Cookie12Sided"
                        property bool expressiveColors: false
                    }
                    property JsonObject bluetooth_fill_cards: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject pc_battery_bars: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject pc_battery_cable: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject devices_battery_list: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject devices_battery_list_1x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject bluetooth_earbuds_stem: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject email_inbox: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject email_inbox_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject quick_actions: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                        property string bottomButton1: "translator"
                        property string bottomButton2: "phone"
                    }
                    property JsonObject ai_chat: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject notes_widget: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject notes_widget_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                    }
                    property JsonObject media_cd: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool dynamicAlbumColors: false
                        property bool enableShadows: false
                        property bool enableInnerShadow: false
                        property int widgetSize: 100
                    }
                    property JsonObject media_poster: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property string artShape: "Puffy"
                        property bool accentTitle: true
                        property bool showPlayLabel: true
                    }
                    property JsonObject media_neural_fade: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                    }
                    property JsonObject media_neural: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property bool showPlayerChip: true
                        property bool showTimes: true
                    }
                    property JsonObject media_neural_tall: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property bool useSchemeBackground: false
                        property bool showPlayerChip: true
                        property bool showTimes: true
                    }
                    property JsonObject media_neural_square: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property bool useSchemeBackground: false
                        property bool showPlayerChip: true
                        property bool showTimes: true
                    }
                    property JsonObject media_deck: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property bool showPlayerChip: true
                        property bool showTimes: true
                    }
                    property JsonObject media_halo: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property bool morphArt: true
                        property bool wavyRing: true
                    }
                    property JsonObject media_cover: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool dynamicAlbumColors: false
                        property int blurStrength: 70
                        property bool artistChip: true
                    }
                    property JsonObject media_lyrics: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property string colorVariant: "onSurface"
                    }
                    property JsonObject compact_media: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool dynamicAlbumColors: false
                        property string backgroundShape: "Rectangle"
                        property bool enableShadows: false
                        property bool enableInnerShadow: false
                        property int widgetSize: 100
                    }
                    property JsonObject todo_focus: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property bool showPosition: true
                    }
                    property JsonObject todo_board: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject todo_column: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property bool showProgress: true
                    }
                    property JsonObject timer_pomodoro: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property bool wavyRing: true
                    }
                    property JsonObject timer_stopwatch: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject timer_countdown: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject translator_widget: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property list<string> quickLanguages: ["en", "pt-BR", "es", "fr", "de", "ja"]
                    }
                    property JsonObject phone_key: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject phone_deck: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject phone_tower: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject send_drop: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property string backend: "kdeconnect"
                        property string kdeDevice: ""
                        property string localsendIp: ""
                        property string localsendAlias: ""
                    }
                    property JsonObject converter_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property string category: "length"
                        property string from: "cm"
                        property string to: "in"
                        property real value: 1
                    }
                    property JsonObject shelf_1x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject shelf_2x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject shelf_1x2: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject favorites_1x1: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property bool showLabels: true
                    }
                    property JsonObject favorites_row: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property bool showLabels: true
                    }
                    property JsonObject search_pixel: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property string logo: "google" // google | distro | spark
                        property string hint: ""
                        property string action1: "lens"
                        property string action2: "music_rec"
                        property string action3: "ai_chat"
                    }
                    property JsonObject search_shortcuts: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                        property string hint: ""
                        property string barAction: "ai_chat"
                        property string shortcut1: "clipboard"
                        property string shortcut2: "emojis"
                        property string shortcut3: "files"
                        property string shortcut4: "lens"
                    }
                    property JsonObject session_grid: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject water_glass: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 400
                        property real y: 120
                        property int widgetSize: 100
                    }
                    property JsonObject neural_clock_orbit: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_clock_horizon: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_date_year: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_calendar_month: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_devices_levels: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_bluetooth_wave: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_water_tide: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_water_petals: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                    }
                    property JsonObject neural_search: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property int widgetSize: 100
                        property bool showBackground: true
                        property bool useSchemeBackground: false
                        property string shortcut1: "clipboard"
                        property string shortcut2: "files"
                        property string shortcut3: "ai_chat"
                    }
                    property JsonObject neural_dashboard_clock: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_media: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_weather: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_timer: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_pomodoro: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_resources: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_sports: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_calendar: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject neural_dashboard_countdown: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property string layout: "1x1"
                        property int widgetSize: 100
                        property bool showBackground: true
                    }
                    property JsonObject water_reminder: JsonObject {
                        property bool enable: false
                        property string placementStrategy: "free"
                        property real x: 200
                        property real y: 200
                        property bool expressiveColors: false
                        property int dailyGoal: 8
                        property int intervalHours: 2
                        property string reminderText: "Time to hydrate! 💧"
                    }
                    property bool enableInnerShadow: false
                    property bool enableShadows: false
                    property bool enableGrid: false
                    property bool enableSnap: true
                    property real widgetsScale: 1.0
                    property bool lockWidgetPositions: false
                }
                property list<string> screenList: []
                property string wallpaperPath: ""
                property bool centeredWallpaper: false
                property string centeredWallpaperShape: "Cookie7Sided"
                property int centeredWallpaperSize: 400
                property string centeredWallpaperColor: "primaryContainer"
                property bool centeredWallpaperOnlyWhenLocked: false
                property string centeredWallpaperImage: ""
                property string wallpaperAnimation: "magic"
                property bool enableWallpaperPreview: false
                property string thumbnailPath: ""
                property JsonObject desktopWallpapers: JsonObject {
                    property bool enable: false
                    property var paths: ({})
                }
                property bool pauseVideoWhenCovered: true
                property bool hideWhenFullscreen: true
                property bool konachanSpicy: false
                property bool konachanOnlyYuri: false
                property string konachanExtraTags: ""
                property JsonObject parallax: JsonObject {
                    property bool vertical: false
                    property bool autoVertical: false
                    property bool enableWorkspace: false
                    property real workspaceZoom: 1.07 // Relative to wallpaper size
                    property bool enableSidebar: false
                    property real widgetsFactor: 1.2
                    property bool loop: true
                    property bool invertHorizontal: false
                    property bool invertVertical: false
                    property int intensity: 4
                }
                property bool enable: true // if someone wants to use an external wallpaper manager, note that its not fully tested but it should just disable background.qml from being loaded
                property bool blurGradientExperiment: false
                property JsonObject referenceResolution: JsonObject {
                    property int width: 1920
                    property int height: 1080
                }
                property list<var> activeWidgets: []
                property bool scaleLargeWallpapers: false
                property string centeredBackground: "#000000"
                property bool animateWallpaperChanges: true
                property string sandTransitionQuality: "auto" // auto | low | medium | high | full
                property int sandTransitionDuration: 3600
                property bool zoomOutEnabled: true  // master toggle for zoom-out animations
                property bool useBackgroundOverviewAlways: false // keep overview background style permanently active on desktop
                property real desktopIconScale: 1.5
                property bool desktopIconsLocked: false
                property JsonObject desktopIcons: JsonObject {
                    property string spacing: "normal" // compact (80) | normal (100) | wide (120)
                    property bool autoArrange: false // a drop lands on the nearest free cell
                    property string origin: "topLeft" // topLeft | topRight | bottomLeft | bottomRight
                    property string flow: "columns" // columns: fill down first | rows: fill across first
                    property bool avoidPanels: true // keep the bar's and the dock's edges clear
                    property int margin: 12 // extra gap on every edge of the work area
                    property string sortBy: "name" // name | type | added | used
                    property bool sortDescending: false
                    property bool keepSorted: false // re-sort whenever an icon comes or goes
                    property bool stacks: false // one stack per kind: apps, folders, files
                    property bool hidden: false // a clean desktop; the icons stay stored
                    property string labels: "always" // always | hover | never
                    property int labelLines: 2 // 1 | 2
                    property string labelStyle: "auto" // auto | shadow | pill
                    property string iconBackground: "none" // none | translucent | circle | squircle
                    property bool runningBadges: true // the dock's "open" dot under running apps
                    property bool notificationBadges: true // unread count from the app's notifications
                    property bool linkBadges: true // the shortcut arrow on linked (dropped) files and folders
                    // How folders are drawn: the icon theme's folder, a Material shape
                    // with a symbol, or the file manager's folder with its papers.
                    property string folderArt: "fileManager" // theme | shapes | fileManager
                    // Pictures inside a folder drawn on its icon (Dolphin's folder thumbnails).
                    property bool folderPreviews: false
                    // Folder symbols outlined at rest, filled on hover and selection.
                    property bool outlineFolderSymbols: false
                    // The launch pad: sections of icons named by their entry name or
                    // path, each on a card at its own rectangle (x, y, width, height,
                    // set by dragging and resizing the card; a section without one
                    // gets one `groupColumns` cells wide under the lowest card), with
                    // a caption over it; `shelf` draws the cards, tonal, each in a colour
                    // family (`color`: primary | secondary | tertiary | neutral; none
                    // = by position). Icons in no section - the arrivals strip - stay bare.
                    property list<var> groups: [] // [{ "title": "Study", "items": ["M1 MCB", "Scrims"], "x": 8, "y": 110, "width": 264, "height": 191, "color": "tertiary" }]
                    property int groupColumns: 3
                    property bool shelf: false
                    // A soft shadow under every icon; hovering lifts the icon and
                    // warms the shadow into a glow of the primary colour.
                    property bool iconShadow: false
                    // How app groups are drawn; a group can override both in its own
                    // menu. auto follows the icon background, as groups always did.
                    property string groupShape: "auto" // auto | rounded | squircle | circle | cookie | clover
                    property string groupColor: "auto" // auto | primary | secondary | tertiary | neutral | glass
                    property string groupIconMask: "auto" // auto | none | rounded | squircle | circle
                }
                property bool windowZoomOnOverview: true // fake window scale-out during overview (GNOME-like)
                property bool windowZoomLiveCapture: true // keep screencopy live instead of freezing on overview open
                property string overviewBackgroundStyle: ""
                property bool realGnomeAllMonitors: false
                property bool materialShapeShadow: false
                property real materialShapeScale: 1.0
                property bool cheatsheetZoomOut: true
                property bool overviewZoomOut: true
                property bool workspaceBlur: false
                property string lockscreenWallpaperPath: ""
                property bool useSeparateLockscreenWallpaper: false
                property string lightModeWallpaperPath: ""
                property bool useSeparateLightModeWallpaper: false
                property list<var> monitorWallpapers: []
                property string videoBackend: "mpvpaper"
                property bool videoPauseWhenWindowsOpen: false
                property bool videoPauseOnLock: true
                property list<var> videoFrameTimes: []
                property bool videoDownscale: true
                property bool upscaylPrompt: true
                property string upscaylModel: "upscayl-standard-4x"
                property string videoPlaybackSource: ""
                property string videoPlaybackPath: ""
                property bool useWallpaperEngine: false
                property string wallpaperEngineId: ""
                property string wallpaperEngineAssetsPath: ""
                property bool wpeSilent: true
                property real wpeVolume: 50
                property bool wpeNoAutoMute: false
                property bool wpeNoAudioProcessing: false
                property int wpeFps: 30
                property int wpeRecordDuration: 15
                property string wpeScreenSpan: ""
                property string wpeScaling: "default"
                property bool wpeDisableMouse: false
                property bool wpeDisableParallax: false
                property bool wpeNoFullscreenPause: false
                property bool wpePauseWhenWindowsOpen: false
                property int zoomOutStyle: 2
                property bool blurWhenWindowsOpen: true
                property int blurWhenWindowsOpenRadius: 41
                property JsonObject gradientBlur: JsonObject {
                    property bool enable: false
                    property int radius: 50
                    property string direction: "top-to-bottom"
                }
                property JsonObject depthEffect: JsonObject {
                    property bool enable: false
                    // The model a picture without its own choice uses; "" = the
                    // first installed one.
                    property string model: ""
                    // Each widget's outline, in the widget's own colour, drawn
                    // over the subject where the subject covers the widget.
                    property bool outline: false
                    // A notification when a model starts cutting a picture and
                    // when it is done.
                    property bool notify: true
                    // Per picture, from Edit Mode's Wallpaper tab:
                    //   [{ path, model }]   model "off" = no cutout for it
                    property list<var> wallpapers: []
                }
                property JsonObject mediaMode: JsonObject {
                    property bool immersive: false
                    property bool kineticLyrics: false // Immersive only, BetterLyrics word-timed lines
                    property bool kineticFisheye: false // Fisheye lens over the kinetic lyrics
                    property bool kineticBeatShake: false // Phonk-edit camera hits on the beat (cava)
                    property bool togglePerMonitor: true
                    property string backgroundShape: "Square"
                    property bool enableBackgroundAnimation: true // It **may** cause nausea for someone
                    property bool changeShellColor: true // Changes the shell color to the album color
                    property int backgroundOpacity: 50 // In percent
                    property int backgroundBlurRadius: 120
                    property int visualizerMode: 0 // 0: Off, 1: Waves, 2: Bars, 3: Radial, 4: Halo, 5: Spectrum
                    property bool showLyrics: true
                    property bool showPlayerSwitcher: true
                    property bool showSeekBar: true
                    property bool showVolumeSlider: true
                    property string lyricsTranslationLanguage: ""
                    property int lyricsOffsetMs: 0 // offset in milliseconds for lyrics sync adjustment
                    property JsonObject backgroundAnimation: JsonObject {
                        property bool enable: true
                        property int speedScale: 10 // 1: very slow, 10: default, 20: 2x speed etc.
                    }
                    property JsonObject syllable: JsonObject {
                        property int textHighlightStyle: 1 // 0: vertical, 1: horizontal (not perfect bc its not synced in a word level, but a cool animation to have)
                    }
                    property JsonObject musicVideo: JsonObject {
                        property bool enable: true
                        property int maxResolution: 1080
                        property bool dimBackground: true
                        property int dimOpacity: 60   // percent (0-100)
                        property string searchSuffix: "official music video"
                        property int videoSamplingInterval: 200 // ms between color sampling updates (100-5000)
                    }
                    property JsonObject crossfade: JsonObject {
                        property bool enable: false
                        property int durationSec: 3
                    }
                }
            }

            property JsonObject bar: JsonObject {
                property JsonObject autoHide: JsonObject {
                    property bool enable: false
                    property int hoverRegionWidth: 2
                    property bool pushWindows: false
                    property JsonObject showWhenPressingSuper: JsonObject {
                        property bool enable: true
                        property int delay: 140
                    }
                    property string mode: "instant" // "instant" | "dwell" | "wide" | "cautious"
                    property int hoverDelay: 0
                }
                property bool showFrame: false
                property real frameThickness: 4
                property string frameColor: "black"
                property bool followFrameColor: false
                property bool centerOnlyReserveFrame: false
                property bool bottom: false // Instead of top
                property int cornerStyle: 0 // 0: Hug | 1: Float | 2: Plain rectangle | 3: M3 | 4: M3 Hug | 5: Panel | 6: Split Hug
                property string groupColor: "layer1"
                property bool floatStyleShadow: true // Show shadow behind bar when cornerStyle == 1 (Float)
                property bool expressiveColors: false
                property string theme: "content" // content | primary | secondary | surface
                property bool islandsMode: false
                property bool dropShadow: false
                property int widgetSpacing: 2
                property int widgetPadding: 5
                property string styleMode: "auto" // auto (follows settingsLayout) | custom
                property JsonObject p3Overrides: JsonObject {
                    property bool expressiveColors: false
                    property bool islandsMode: false
                    property bool dropShadow: false
                }
                property bool borderless: false // true for no grouping of items
                property list<var> widgetStyles: []
                property string topLeftIcon: "spark" // Options: "distro" or any icon name in ~/.config/quickshell/ii/assets/icons
                property bool showBackground: true
                property bool verbose: true
                property bool vertical: false
                property JsonObject resources: JsonObject {
                    property string style: "filled"
                    property bool showValue: true
                    property bool alwaysShowSwap: true
                    property bool alwaysShowCpu: true
                    property bool alwaysShowCpuTemp: false
                    property bool alwaysShowDisk: false
                    property bool alwaysShowRam: true
                    property int memoryWarningThreshold: 95
                    property int swapWarningThreshold: 85
                    property int cpuWarningThreshold: 90
                    property string colorMode: "primary" // Sculpt style colour
                    property string sculptVariant: "pressure" // Sculpt style: pressure | bars | trace
                    property bool showPercentageText: true
                    property bool expressivePopup: true
                    property bool showDocker: true
                }
                property JsonObject aiUsage: JsonObject {
                    property int tokenLimit: 1000000
                    property int updateInterval: 60
                }
                property JsonObject dynamicIsland: JsonObject {
                    property string visualizerStyle: "dots"
                    property bool showMediaControls: false
                    property string leftWidget: "none"
                    property string rightWidget: "none"
                    property JsonObject notchMode: JsonObject {
                        property bool enable: false
                        property int expandAnimDuration: 250
                        property int fadeDelay: 0
                        property list<string> visibleWidgets: []
                        property bool overlapApps: false
                    }
                }
                property JsonObject divider: JsonObject {
                    property string style: "rect"
                    property int spacing: 20
                }
                property JsonObject layouts: JsonObject {
                    property list<string> leftLayout: ["leftSidebarButton", "activeWindow"]
                    property list<string> middleLayout: ["resources", "media", "workspaces", "clockWidget", "utilButtons", "batteryIndicator"]
                    property list<string> rightLayout: ["sysTray", "systemIcons"]
                    property JsonObject kept: JsonObject {
                        property list<string> iiLeft: []
                        property list<string> iiMiddle: []
                        property list<string> iiRight: []
                        property list<string> end4pcLeft: []
                        property list<string> end4pcMiddle: []
                        property list<string> end4pcRight: []
                    }
                    property list<var> left: [
                        {
                            "centered": false,
                            "id": "policies_panel_button",
                            "visible": true
                        },
                        {
                            "centered": false,
                            "id": "workspaces",
                            "visible": true
                        },
                        {
                            "centered": false,
                            "id": "record_indicator",
                            "visible": false
                        },
                        {
                            "centered": false,
                            "id": "mode_indicator",
                            "visible": false
                        }
                    ]
                    property list<var> center: [
                        {
                            "centered": false,
                            "id": "clock",
                            "visible": true
                        },
                        {
                            "centered": false,
                            "id": "weather",
                            "visible": true
                        }
                    ]
                    property list<var> right: [
                        {
                            "centered": false,
                            "id": "system_tray",
                            "visible": true
                        },
                        {
                            "centered": false,
                            "id": "dashboard_panel_button",
                            "visible": true
                        },
                        {
                            "centered": false,
                            "id": "power",
                            "visible": true
                        }
                    ]
                }
                property list<string> screenList: [] // List of names, like "eDP-1", find out with 'hyprctl monitors' command
                property JsonObject utilButtons: JsonObject {
                    property bool showScreenSnip: true
                    property bool showColorPicker: false
                    property bool showMicToggle: false
                    property bool showKeyboardToggle: true
                    property bool showDarkModeToggle: true
                    property bool showPerformanceProfileToggle: false
                    property bool showScreenRecord: false
                    property bool showWallpaperToggle: false
                    property bool isRecording: false
                    property string colorMode: "primary"
                    property string sculptVariant: "toolbar" // Sculpt style: toolbar | media | shapes
                    property bool showPhoneMirror: false
                    property bool showLiveDraw: true
                }
                property JsonObject workspaces: JsonObject {
                    property bool monochromeIcons: true
                    property int shown: 10
                    property bool showAppIcons: true
                    property string indicatorStyle: "dot"
                    property string style: "default"
                    property bool alwaysShowNumbers: false
                    property int showNumberDelay: 300 // milliseconds
                    property list<string> numberMap: ["1", "2"] // Characters to show instead of numbers on workspace indicator
                    property bool useNerdFont: false
                    property string colorMode: "primary"
                    property bool useWorkspaceMap: false
                    property list<var> workspaceMap: [0, 10]
                    property int maxWindowCount: 2 // Maximum windows to show in one workspace
                    property int activeIndicatorOpacity: 100 // 0-100
                    property bool dynamicWorkspaces: false
                    property bool useMaterialShapeForActiveIndicator: false
                    property bool useRandomShapeForActiveIndicator: true
                    property bool useDirectionArrowForActiveIndicator: false
                    property string activeIndicatorShape: "Pentagon"
                    property bool dockShowActiveIndicator: true
                    property bool dockShowWindowDots: true
                    property bool dockHoverEffect: true
                    property bool dockShowAppIcons: true
                    property JsonObject arranger: JsonObject {
                        property bool autoCloseGaps: false // Close a gap as soon as one appears
                        property string currentGap: "onswitch" // Gap on the current workspace: "onswitch" | "immediate" | "never"
                        property int delay: 600 // ms of quiet before an automatic close fires
                    }
                    property list<var> homes: []
                }
                property JsonObject weather: JsonObject {
                    property bool enable: false
                    property bool enableGPS: true // gps based location
                    property string city: "" // When 'enableGPS' is false
                    property bool useUSCS: false // Instead of metric (SI) units
                    property int fetchInterval: 10 // minutes
                }
                property JsonObject indicators: JsonObject {
                    property JsonObject notifications: JsonObject {
                        property bool showUnreadCount: false
                    }
                    property JsonObject record: JsonObject {
                        // Minimal drops the elapsed time and keeps the mark, in
                        // every design. See RecordIndicator.qml.
                        property bool minimal: false
                        property string expressiveVariant: "capsule" // capsule | badge | ribbon
                        property string neuralVariant: "duo" // duo | slab | meter
                        // `alert` is the error family — the default here, and the
                        // only widget entitled to it. See BarWidgetPalette.
                        property string colorMode: "alert" // alert | tonal | vibrant | neutral
                        property bool showLabel: true
                        property bool animateDigits: true
                    }
                }
                property JsonObject tooltips: JsonObject {
                    property bool enable: true
                    property bool clickToShow: false
                    property string style: "default"
                    property bool stickyHover: true
                    property bool stickyHoverOverridden: false
                    property int openDelay: 60
                    property int closeDelay: 180
                    property real popupScaleMultiplier: 1.0
                    property string popupTheme: "auto" // auto (follows settingsLayout) | classic | expressive
                    property bool enableTooltips: true
                    property bool enablePopups: true
                    property bool compactPopups: false
                    property bool enableColorPickerPopup: true
                    property bool enableBluetoothConnectionPopup: true
                    property bool enableDisplayModesPopup: true
                    property bool displayModesOnHotplug: true
                    property bool enableKeyboardLayoutTransitionPopup: true
                }
                property JsonObject media: JsonObject {
                    property string preferredPlayer: ""
                    property bool alwaysVisible: false
                    property bool onlyTitle: false
                    property int maxWidth: 280
                    property int minWidth: 100
                    property bool showLyrics: false
                }
                property bool enable: true
                property bool expressiveGroupColor: false
                property JsonObject clock: JsonObject {
                    property string colorMode: "primary"
                    property bool showSeconds: false
                    property bool secondaryOpposite: false
                    property bool showPrimary: true
                    property bool showSecondary: true
                    property bool swapPrimaryWithSecondary: false
                    // false drops the weekday (ddd/dddd) from the date the clock shows.
                    property bool showDayName: true
                }
                property JsonObject styles: JsonObject {
                    property string activeWindow: "default"
                    property string clock: "expressive" // default, material, expressive, neural, relief
                    property string media: "default" // default | expressive | neural | ring | tonal
                    property string audioVisualizer: "neural" // default | neural
                    property string notification: "default" // notifications_button: default | expressive
                    property string utilButtons: "expressive" // default | expressive | segments | sculpt
                    property string workspaces: "default" // default | minimal | expressive | dock | index
                    property string weather: "expressive" // default | expressive | horizon | tessera | sculpt
                    property string dashboard: "expressive" // default | expressive | orbs | sculpt
                    property string resources: "expressive" // default | expressive | sculpt
                    property string policies: "expressive" // default | expressive | outline
                    property string power: "expressive" // default | expressive | solid | dot
                    property string battery: "expressive"
                    property string systray: "expressive"
                    property string bluetooth: "expressive" // default | expressive | sculpt
                    property string keyboard: "expressive" // default | material | expressive | sculpt
                    property string sports: "expressive"
                    property string portWatcher: "expressive"
                    property string networkSpeed: "default" // default | expressive
                    property string aiPlanUsage: "expressive"
                    property string passwordManager: "expressive" // default | expressive
                    property string search: "default" // default | expressive | neural | sculpt
                    property string date: "default"
                    property string timer: "expressive" // default | expressive | sculpt
                    property string recordIndicator: "expressive" // default | expressive | neural
                }
                property JsonObject activeWindow: JsonObject {
                    property string colorMode: "primary"
                    property bool fixedSize: false
                    property int customSize: 225
                    property bool showOnAllMonitors: false
                    property bool animateTransition: true
                }
                property JsonObject weatherWidget: JsonObject {
                    property string horizonVariant: "balanced" // balanced | inverted | minimal
                    property string tesseraVariant: "paired" // paired | contrast | bare
                    property string sculptVariant: "poster" // Sculpt style: poster | stamp | daylight
                    property bool sculptShowDetails: true // Sculpt poster/daylight: condition, city, next sunrise/sunset
                    property string colorMode: "tonal" // Material pairs: tonal | vibrant | neutral
                }
                property int dynamicIslandSpacingHorizontal: 48
                property int dynamicIslandSpacingVertical: 16
                property bool dynamicIslandLoadBalance: true
                property JsonObject floatingNotch: JsonObject {
                    property bool enable: false
                    property bool autoHide: false
                    // How long the pointer has to rest on the island before it opens
                    // its expanded face. Hovering reveals the contracted face at once.
                    property int hoverExpandDelayMs: 600
                    // The island's outer shell. "notch" hangs from the top edge with
                    // concave shoulders; "sculpted" is the same notch with each side one
                    // long S flaring into the edge; "island" is a free-floating pill
                    // that slides out of view when it hides. All host the same widgets.
                    property string shape: "notch"
                    // A second, round surface beside the island. When media or a
                    // workspace change arrives while the island already shows something,
                    // it moves out into the bubble instead of taking the island over.
                    property bool auxiliaryBubble: true
                    property string bubbleStyle: "classic" // "classic": each on its own; "stacked": a liquid pile a side
                    property int bubbleStackSize: 4 // Most bubbles drawn per pile, the counter included
                    property bool bubbleStackFan: true // Hovering a pile spreads it
                    property bool bubbleNews: true // A bubble with news comes to the front and says it
                    property bool timerAtHand: false // The timer bubble stays with nothing counting, to start one from
                    property int bubbleLiquidity: 100 // Percent: how much a pile stretches, wobbles and clings
                    // The wallpaper picker opens inside the island - one row of
                    // wallpapers with the path above and the toolbars below - instead of
                    // the full-screen selector. Off gives back the standalone selector.
                    property bool integratedWallpaperBrowser: true
                    // How the island's picker lays its wallpapers out: "carousel" (a
                    // cover-flow that loops) or "row" (the plain row of four).
                    property string wallpaperBrowserStyle: "row"
                    // The workspace overview under the island is a small fixed grid
                    // (2 x 3) that opens with the island instead of playing its own
                    // entrance. Off gives back the desktop overview's own layout,
                    // scale and animations, which the settings page then unlocks.
                    property bool integratedOverview: true
                    // The session menu opens inside the island - the same eight actions
                    // in the same four-by-two grid - instead of the full-screen session
                    // screen. Off gives back the session screen.
                    property bool integratedSessionMenu: true
                    // The colour picker's result and an incoming LocalSend transfer are
                    // shown in the island, in the popup's own vertical layout, instead
                    // of as floating cards by the screen edge.
                    property bool integratedPopups: true
                    // Password prompts on the island. Every route is opt-in: `sudo -A` (and
                    // SUDO_ASKPASS without a terminal), plain `sudo` typed in a terminal,
                    // polkit, and ssh/git passphrases. See AskpassService.
                    property bool askpassSudo: false
                    property bool askpassTerminal: false
                    property bool askpassPolkit: false
                    property bool askpassSsh: false
                    // "card" or "pill": prompts from sudo -A / GUI apps, and from terminals.
                    property string askpassStyle: "card"
                    property string askpassTerminalStyle: "pill"
                    property bool dropShadow: false
                    property bool onlyShowOnSingleMonitor: false
                    property string singleMonitorName: ""

                    // Disables
                    property bool disableWorkspaces: false
                    // The workspace change moves out into an auxiliary bubble beside
                    // the island. Off keeps the strip on the island itself.
                    property bool disableWorkspacesBubble: false
                    property bool disableKeyboard: false
                    property bool disableWifi: false
                    property bool disableBluetooth: false
                    property bool disableMedia: false
                    // Media bubble stays open as a wide pill with the lyric / track name.
                    property bool pinMediaBubble: false
                    property bool disableNotification: false
                    property bool disableOsd: false
                    property bool disableRecording: false
                    property bool disableDictation: false
                    property bool disableTimer: false
                    property bool disableClipboard: false
                    property bool disableLocalSend: false
                    property bool disableKdeConnectInLocalSend: false
                    property bool disableProgress: false
                    property bool disableBattery: false
                    // Side glances: opt-in, unlike the announcement notches.
                    property bool disableEarbuds: true
                    property bool disableWeather: true
                    property bool disableBatteryGlance: true
                    property bool disableDate: true
                    property bool disableAiStatus: false
                    property bool disableMode: false
                    property bool disableUpdate: false
                    // Sensor-in-use dot beside the clock (microphone, camera, screen share).
                    property bool disablePrivacy: false
                    // A call ringing on the paired phone, then the call in progress.
                    property bool disablePhoneCall: false
                    // Any fingerprint request (sudo, polkit) asks for a touch here.
                    property bool disableFingerprint: false
                    // A ringing alarm; replaces the fullscreen alarm popup while on.
                    property bool disableAlarm: false
                    // Alt+Tab draws on the island (off: the floating switcher panel instead).
                    property bool disableWindowSwitcher: false
                    // A Medium/Strong reminder alerting; replaces the full-screen reminder alert.
                    property bool disableReminder: false
                    // The next reminder within the hour beside the clock. On by default,
                    // unlike the other glances: it is only there in the hour before one.
                    property bool disableReminderSoon: false
                    // The next calendar event from 15 min before it starts, as an auxiliary bubble.
                    property bool disableEvent: false
                    property bool disableSongRec: false
                    // Live games of the teams in the bar's sports team filter.
                    property bool disableSports: false
                    // Phone live notifications relayed by the optional ii tools Android app.
                    property bool disablePhoneLive: false
                    property bool disableVpn: false
                    // A Discord voice call: the join, then who is talking beside the clock.
                    property bool disableDiscordVoice: false
                    // The phone's camera or microphone streaming into this computer.
                    property bool disablePhoneLink: false
                    // The phone mirrored into a scrcpy window, full screen or one app.
                    property bool disablePhoneMirror: false
                    // The tray's programs as an auxiliary bubble beside the island: the
                    // icons contracted, the aligned grid of programs expanded. Opt-in,
                    // like the side glances — the bar's tray already carries the same set.
                    property bool disableSystemTray: true
                    // EasyEffects' preset as a bubble for as long as it runs: scroll to
                    // switch, rest on it for the presets, bypass and the app.
                    property bool disableEasyEffects: false
                    // A new critical System Health problem (a service failed, a program
                    // crashed), with the fix as its button.
                    property bool disableHealth: false
                    property bool clickToExpand: false
                    property bool centerInBar: false // "Dynamic Island in bar center" integration mode
                }
                property int barGroupStyle: 0 // 0: Pills | 1: Island | 2: Transparent (or maybe line-separated in the future)
                property bool useMaterialSymbolForTopLeftIcon: false
                property int barBackgroundStyle: 1 // 0: Transparent | 1: Visible | 2: Adaptive
                property bool transparentGlow: true
                property string expressiveColorTheme: "content"
                property bool amoledBackground: false // Pure black, opaque bar and dynamic island background
                property bool enableVolumeScroll: true
                property bool enableBrightnessScroll: true
                property bool sidebarClickOpen: true
                property JsonObject audioVisualizer: JsonObject {
                    property string neuralVariant: "bars" // bars | wave | dots
                    property int lengthPx: 136
                    property int sensitivity: 100
                    property bool hideWhenIdle: false
                }
                property JsonObject mediaPlayer: JsonObject {
                    property string colorMode: "primary"
                    property string popupStyle: "android" // "default" | "expressive" | "android"
                    property bool expressivePopup: false
                    property bool useFixedSize: false
                    property int customSize: 200
                    property int maxSize: 400
                    property bool enableVolumeScroll: false
                    property JsonObject artwork: JsonObject {
                        property bool enable: false
                    }
                    property JsonObject lyrics: JsonObject {
                        property bool enable: true
                        property int customSize: 300
                        property string style: "scroller" // Options: scroller, static
                        property bool useGradientMask: true
                    }
                }
                property JsonObject aiPlanUsage: JsonObject {
                    property string colorMode: "primary"
                    property bool enabled: true
                    property bool autoRefresh: true
                    property int refreshInterval: 300000
                    // Enabling a remote provider authorizes read-only quota
                    // requests with credentials discovered from its client.
                    // Tokens are never copied into config.json or the cache.
                    property bool claudeNetworkEnabled: true
                    property list<string> enabledProviders: ["chatgpt", "claude", "antigravity"]
                    property string visualization: "resource" // resource | semicircle | circle | shape | bar | text | capsule | mood | duo
                    property string percentMode: "remaining" // remaining | used
                    property bool showWindowLabel: false
                    property bool hideWhenUnavailable: false
                    property int lowRemainingThreshold: 20
                }
                property JsonObject networkSpeed: JsonObject {
                    property string mode: "both" // both | download | upload
                    property string unit: "bytes" // bytes | bits
                    property string expressiveVariant: "capsule" // capsule | split | graph | rows
                    property string colorMode: "primary"
                    property bool showUnit: true
                    property bool compact: false
                    property bool hideWhenOffline: false
                }
                property JsonObject passwordManager: JsonObject {
                    property string colorMode: "primary"
                    // auto | bitwarden | rbw | pass — auto takes the first CLI found.
                    property string provider: "auto"
                    // Seconds before a copied secret leaves the clipboard (0 = never).
                    property int clipboardClear: 30
                    // Minutes without use before the vault locks again (0 = never).
                    property int autoLock: 15
                    property bool lockWithScreen: true
                    // Put the login matching the focused window first.
                    property bool suggestForWindow: true
                    // Keep the backend session alive for this boot and gate
                    // re-opening behind PAM (fingerprint / system password) or
                    // an optional PIN. Disabled by default for security.
                    property bool quickUnlock: false
                }
                property JsonObject portWatcher: JsonObject {
                    property string colorMode: "primary"
                    property bool enabled: true
                    property bool autoRefresh: true
                    property int refreshInterval: 5000
                    property bool showTcp: true
                    property bool showUdp: true
                    property bool showLoopback: true
                    // Ports without an owning user process (system daemons, other
                    // users) are noise for the widget's purpose, so they are off.
                    property bool showSystem: false
                    property bool exposedOnly: false
                    property bool notifyNewExposed: false
                    property bool hideWhenEmpty: false
                    property int minPort: 1
                    // Stop below the kernel's ephemeral range (32768+). Those are
                    // an app's transient IPC sockets churning, never a port
                    // anybody chose to serve on.
                    property int maxPort: 32767
                    // Comma separated ports or ranges, e.g. "3000, 5173, 8000-8999".
                    property string watchPorts: ""
                    property string ignorePorts: ""
                    property string ignoreProcesses: ""
                    property string sortMode: "port" // port | process | activity
                }
                property JsonObject privacyPill: JsonObject {
                    property bool enabled: true
                    property bool watchCamera: true
                    property bool watchMicrophone: true
                    property bool watchScreen: true
                    // GeoClue keeps its client latched while anything holds a
                    // position source — including this shell's own weather GPS —
                    // so watching it would pin the pill on. Opt-in.
                    property bool watchLocation: false
                    property int pollInterval: 1200
                    // How long the pill stays expanded before collapsing to the dot.
                    property int expandDuration: 4000
                    property bool collapseToDot: true
                    property bool showAppNames: true
                    property string ignoreApps: ""
                }
                property JsonObject searchWidget: JsonObject {
                    property string sizeMode: "compact" // compact | balanced | extended
                    property string sculptVariant: "field" // Sculpt style: field | display | split
                    property string colorMode: "tonal" // tonal | vibrant | neutral
                    property bool showShortcutHint: true
                }
                property JsonObject dateWidget: JsonObject {
                    property string expressiveVariant: "stack" // stack | badge | ribbon
                    property string neuralVariant: "orbit" // orbit | glyph | inlay
                    property string colorMode: "tonal" // tonal | vibrant | neutral
                    property bool uppercase: true
                    property bool showYear: false
                }
                property JsonObject clockWidget: JsonObject {
                    property string neuralVariant: "orbit" // orbit | bloom | dial
                    property string reliefVariant: "split" // split | seam | outline
                    property string colorMode: "tonal" // tonal | vibrant | neutral
                    property bool showMeridiem: true
                }
                property JsonObject sports: JsonObject {
                    property string colorMode: "primary"
                    property bool enable: true
                    property bool showBRA: true
                    property bool showBUND: false
                    property bool showCL: true
                    property bool showCLA: true
                    property bool showEPL: true
                    property bool showLIGA: true
                    property bool showLIG1: false
                    property bool showSERA: false
                    property bool showUECL: false
                    property bool showUEL: false
                    property bool showWC: true
                    property bool showWWC: false
                    property list<var> monitoredLeagues: [
                        {
                            "enabled": true,
                            "league": "bra.1",
                            "name": "Brasileir\u00e3o",
                            "sport": "soccer"
                        },
                        {
                            "enabled": true,
                            "league": "eng.1",
                            "name": "Premier League",
                            "sport": "soccer"
                        },
                        {
                            "enabled": true,
                            "league": "uefa.champions",
                            "name": "Champions League",
                            "sport": "soccer"
                        }
                    ]
                    // Master switch for sports data: off stops every ESPN request
                    // (bar, dock, lock, island, timetable, search, AI, football page).
                    property bool apiEnabled: true
                    property string teamFilter: ""
                    // Teams picked in Settings → APIs → Sports, kept for their crests;
                    // teamFilter stays the list the service matches against.
                    property list<var> followedTeams: []
                    property int updateInterval: 60
                    property int maxCardsPopup: 4
                    property int showBeforeHours: 12
                    property int showAfterMinutes: 180
                    property string activeGameId: ""
                    property bool goalAnimation: true
                    property bool cardAnimation: true
                }
                property bool onlyShowOnSingleMonitor: true
                property string singleMonitorName: ""
                property JsonObject timers: JsonObject {
                    property string colorMode: "primary"
                    property string sculptVariant: "squeeze" // Sculpt style: squeeze | fill | phases
                    property bool showPomodoro: true
                    property bool showStopwatch: true
                    property bool showCountdowns: true
                }
                property JsonObject dashboardButton: JsonObject {
                    property string colorMode: "primary"
                    // Orbs style: a solid disc per indicator, or a ring with the
                    // bar showing through it.
                    property string orbVariant: "filled" // filled | outline
                    property string sculptVariant: "tile" // Sculpt style: tile | chip | cluster
                    // Default style: the gap between indicators, in px, measured
                    // between what each glyph draws rather than between its boxes.
                    property int iconSpacing: 8
                    property bool showCaffeine: true
                    property bool showVolume: false
                    property bool showMic: true
                    property bool showNetwork: true
                    property bool showBluetooth: true
                    property bool showVpn: true
                    property bool showTailscale: true
                    property bool showNotifications: true
                    property bool showPomodoro: true
                    property bool showStopwatch: true
                    property bool showCountdowns: true
                    property bool showEasyEffects: true
                    property bool showDns: true
                    property bool showGameMode: true
                    property bool showPowerProfile: false
                    property bool showMusicRecognition: true
                    property bool showAlarms: true
                }
                property JsonObject keyboardLayout: JsonObject {
                    property string colorMode: "primary"
                    property string sculptVariant: "selector" // Sculpt style: selector | carousel | dial
                    property bool sculptShowName: true // Sculpt dial: the layout's full name beside it
                    property bool secondaryOpposite: false
                    property bool showSecondary: true
                    property bool showPrimary: true
                    property bool swapPrimaryWithSecondary: false
                    property bool uppercaseLayout: false
                }
                property JsonObject battery: JsonObject {
                    property string colorMode: "primary"
                    property bool secondaryOpposite: true
                    property bool showPrimary: true
                    property bool showSecondary: true
                    property bool swapPrimaryWithSecondary: false
                    property bool showPercentageInsideBattery: false
                    property string showPercentage: "off"
                    property bool colorByPowerProfile: true
                }
                property JsonObject systray: JsonObject {
                    property string colorMode: "neutral"
                }
                property JsonObject bluetooth: JsonObject {
                    property string colorMode: "primary"
                    property string sculptVariant: "ring" // Sculpt style: card | ring | badge
                    property bool sculptShowName: true // Sculpt card/badge: the device's name
                    property bool showName: false // Default style: the device's name in place of the percentage
                }
                property JsonObject power: JsonObject {
                    property string colorMode: "primary"
                }
                property JsonObject notificationButton: JsonObject {
                    property string colorMode: "secondaryContainer"
                    property bool recentIcons: false // Glyphs of the apps that notified last instead of the bell
                    property int recentCount: 3
                }
                property JsonObject policies: JsonObject {
                    property string colorMode: "primary"
                }
                property string bluetoothDevicesLayout: "expressive" // Options: classic, expressive
                property JsonObject sizes: JsonObject {
                    property int height: 40 // horizontal mode
                    property int width: 44 // vertical mode
                }
            }

            property JsonObject battery: JsonObject {
                property int low: 20
                property int critical: 5
                property int full: 101
                property bool automaticSuspend: true
                property int suspend: 3
                property int peripheralLow: 20
                property int peripheralCritical: 5
                property bool peripheralNotify: true
                property string style: "android16"
                property string showPercentage: "off"
                property bool notifyCharged: true
                property bool defaultStateWhenFull: false
                property int suspendWarningSeconds: 30
            }

            property JsonObject calendar: JsonObject {
                property string locale: "en-GB"
                property JsonObject events: JsonObject {
                    property bool enable: false
                    property int refreshMinutes: 30
                    property list<var> sources: []
                }
                property JsonObject dashboard: JsonObject {
                    // Focus sessions at the start of linked events and habit
                    // reminders, run by the shell's StudyAutomations.
                    property bool automations: true
                }
                property JsonObject holidays: JsonObject {
                    property bool enable: true
                    // ISO 3166-1 alpha-2, or "auto" to derive it from the system locale
                    property string countryCode: "auto"
                    property bool showInMonthView: true
                }
                property JsonObject timetable: JsonObject {
                    // New events start in khal's configured default calendar
                    // until the user successfully creates one in another
                    // writable calendar. The selected khal collection then
                    // becomes the persistent Timetable default.
                    property string defaultCalendar: ""
                    property list<string> subscriptions: []
                    property JsonObject imports: JsonObject {
                        // Local ICS files and remote read-only subscriptions
                        // are inactive until the user enables calendar sources.
                        property bool enable: false
                        property JsonObject gmailIcs: JsonObject {
                            // Scans only calendar attachments from the active
                            // Gmail account and imports through the same
                            // deduplicating calendar bridge as local files.
                            property bool enable: false
                            property int maxMessages: 25
                            property int scanIntervalMinutes: 60
                        }
                        property JsonObject outlook: JsonObject {
                            // Direct Microsoft Graph calendar mirror. It is
                            // registered as a local read-only khal collection.
                            property bool enable: false
                            property int syncIntervalMinutes: 60
                            property JsonObject icsAttachments: JsonObject {
                                // Mail.Read is used only to locate bounded
                                // .ics/text-calendar files, never mail bodies.
                                property bool enable: false
                                property int maxMessages: 25
                                property int scanIntervalMinutes: 60
                            }
                        }
                    }
                    // ESPN games stay outside khal and are displayed only when
                    // explicitly requested in the Timetable.
                    property bool sportsEvents: false
                    // Number of dates summarized by the month view's agenda rail.
                    property int upcomingHorizonDays: 14
                    // Opt-in: timeline views may replace calendar colours with
                    // a gradient centred on the next event.
                    property bool proximityColorGradient: false
                    property JsonObject moonPhases: JsonObject {
                        // Moon phase badges in the month grid; computed locally,
                        // never fetched from the network.
                        property bool enable: false
                    }
                    property JsonObject birthdays: JsonObject {
                        // Contact birthdays are a read-only projection; they
                        // never create or mutate khal events.
                        property bool enable: false
                    }
                    property JsonObject bedtimeBand: JsonObject {
                        // The Calendar app shades wind-down and the night on
                        // the timeline, on the evenings bedtime applies to.
                        property bool enable: true
                    }
                    property JsonObject googleColors: JsonObject {
                        // Per-event colour exists only in the Google Calendar API
                        // (colorId); the synced .ics files carry no COLOR at all.
                        // Opt-in because it needs the authorized account.
                        property bool enable: false
                        // Hours before the colour map is fetched again.
                        property int refreshHours: 6
                    }
                    property JsonObject notifications: JsonObject {
                        property bool enable: true
                        property list<string> offsets: ["-15m"]
                        property bool dailySummary: false
                        property string dailySummaryTime: "08:00"
                        property bool notifyAllDay: true
                        property bool sound: false
                    }
                }
            }

            property JsonObject cheatsheet: JsonObject {
                // Use a nerdfont to see the icons
                // 0: 󰖳  | 1: 󰌽 | 2: 󰘳 | 3:  | 4: 󰨡
                // 5:  | 6:  | 7: 󰣇 | 8:  | 9: 
                // 10:  | 11:  | 12:  | 13:  | 14: 󱄛
                property string superKey: ""
                property bool useMacSymbol: false
                property bool splitButtons: false
                property bool useMouseSymbol: false
                property bool useFnSymbol: false
                property bool hideElements: false
                property JsonObject fontSize: JsonObject {
                    property int key: Appearance.font.pixelSize.smaller
                    property int comment: Appearance.font.pixelSize.smaller
                }
                property JsonObject aiUsage: JsonObject {
                    property bool enable: true
                    property int refreshSeconds: 60
                }
                property bool keepLastTabLoaded: false
                property bool filterUnbinds: true
                property bool enableGmail: true
                property bool enableTimetable: true
                property bool timetableTodayFirst: false
                property bool enablePeriodicTable: false
                property bool enableAminoAcids: false
                property string aminoAcidScheme: "seven"
                property bool enableCommands: true
                property bool commandsTagsSidebar: false
                property bool enableWorkspaceProfiles: false
                property bool enableTypingTest: true
                property bool enableDevTools: false
                property bool enableFootball: false
                property JsonObject football: JsonObject {
                    property list<string> leagues: ["eng.1", "esp.1", "ita.1", "ger.1", "fra.1", "bra.1", "uefa.champions", "conmebol.libertadores"]
                    property list<var> favoriteTeams: []
                    property int refreshInterval: 30
                }
            }

            property JsonObject conflictKiller: JsonObject {
                property bool autoKillNotificationDaemons: false
                property bool autoKillTrays: false
            }

            property JsonObject crosshair: JsonObject {
                // Valorant crosshair format. Use https://www.vcrdb.net/builder
                property string code: "0;P;d;1;0l;10;0o;2;1b;0"
                property bool autoPin: false
            }

            property JsonObject dock: JsonObject {
                property bool enable: false
                property bool monochromeIcons: true
                property real height: 60
                property real hoverRegionHeight: 2
                property bool pinnedOnStartup: false
                property bool lockPinnedApps: false
                property bool hoverToReveal: true // When false, only reveals on empty workspace
                property list<string> pinnedApps: [ // IDs of pinned entries
                    "explorer", "Microsoft.WindowsTerminal_8wekyb3d8bbwe!App",]
                property list<string> ignoredAppRegexes: []
                property bool showBackground: true
                property string style: "float"
                property string position: "bottom"
                property bool showBorder: true
                property real borderWidth: 1
                property string borderColor: "layer0Border"
                property string backgroundColor: "layer0"
                property real radius: 23
                property bool followFrameColor: false
                property bool showPreviews: true
                property real iconSize: 35
                property real iconSpacing: 0
                property bool showPinButton: true
                property bool showAppsButton: true
                property bool showMedia: false
                property list<string> screenList: []
                property bool smartGrouping: false
                property bool isolateMonitors: false
                property bool showOnlyOnFocusedMonitor: false
                property bool onlyShowOnSingleMonitor: true
                property string monitor: ""
                property bool lockReorder: false
                property bool dimInactiveIcons: false
                property real dockRadius: -1
                property real widgetRadius: -1
                property bool squareWidgetBackgrounds: true
                property JsonObject glass: JsonObject {
                    property bool widgets: true
                    property bool icons: true
                    // Off: only the logo, straight on the dock.
                    property bool iconPlates: true
                    // How much of the surface colour the glass carries.
                    property real tint: 0.3
                }
                property bool enableMagnification: false
                property real magnificationScale: 1.5
                property real magnificationInfluenceRadius: 2.35
                property string magnificationCurve: "cosine"
                property string magnificationMotion: "balanced"
                property bool magnificationDynamicSpacing: true
                property string dockStyle: "floating"
                property bool islandsStyle: false
                property real islandSpacing: 8
                property bool gradientBlur: false
                property bool edgeShadow: false
                property bool enableAppGroups: true
                property bool autoOverflowGroup: true
                property bool enableShapeMask: true
                property string shapeMask: "Circle"
                property string runningIndicatorStyle: "dot"
                property int runningIndicatorLength: 10
                property int runningIndicatorThickness: 3
                property int runningIndicatorMaxVisible: 5
                property bool runningIndicatorScaleWithDock: true
                property bool runningIndicatorNeutralColor: false
                property bool hideOnEmptyWorkspace: false
                property bool enablePreview: true
                property bool enableAppTooltip: false
                property bool blockHoverInFullscreen: true
                property bool enableMediaWidget: false
                property bool mediaSquare: false
                property bool weatherSquare: false
                property string weatherStyle: "now" // now, hours, range
                property JsonObject widgetColors: JsonObject {
                    // Empty scheme preserves each widget's own dynamic colors.
                    property string scheme: ""
                    property real backgroundOpacity: 1
                    // One entry per customized kind, shared by both sizes.
                    property list<var> overrides: []
                }
                property bool enableWeatherWidget: false
                property bool enableSportsWidget: false
                property bool enableLivePreviewWidget: false
                property bool enableTasksWidget: false
                property bool enableWidgetStack: false
                property list<string> widgetStackItems: ["media", "weather", "tasks"]
                property JsonObject overviewButton: JsonObject {
                    // A picture from assets/icons, else a Material Symbol by
                    // name (empty: "apps").
                    property string iconFile: ""
                    property string symbol: ""
                    // The picture is black-and-white and takes the theme's
                    // colour (Settings measures it when the icon is picked).
                    property bool iconTint: true
                    property string shape: "SoftBurst"
                    property bool alwaysShowShape: false
                }
                property JsonObject widgetShapes: JsonObject {
                    property string stack: ""
                    property string media: ""
                    property string weather: ""
                    property string tasks: ""
                    property string sports: ""
                    property string livePreview: ""
                    property string phone: ""
                    property string pin: ""
                    property string trash: ""
                }
                property list<var> utilityWidgets: []
                property JsonObject utilities: JsonObject {
                    property JsonObject clock: JsonObject {
                        property string squareShape: ""
                    }
                    property JsonObject calendar: JsonObject {
                        property string squareShape: ""
                    }
                    property JsonObject notifications: JsonObject {
                        property string squareShape: ""
                        property bool appIcon: false
                    }
                    property JsonObject dashboard: JsonObject {
                        property string squareShape: ""
                        property bool showTray: true
                        property bool showNetwork: true
                        property bool showVolume: true
                        property bool showBluetooth: true
                        property bool showNotifications: true
                        property bool showBattery: true
                        // Icons the bar shows only while they are on: muted mic, alarm, VPN...
                        property bool showStatus: true
                        // The time over the date, at the end of the row.
                        property bool showClock: false
                    }
                    property JsonObject battery: JsonObject {
                        property string squareShape: ""
                    }
                    property JsonObject disk: JsonObject {
                        property string squareShape: ""
                    }
                    property JsonObject stopwatch: JsonObject {
                        property string squareShape: ""
                        property bool clickToggles: true
                    }
                    property JsonObject timer: JsonObject {
                        property string squareShape: ""
                        // Quick-start durations, in minutes.
                        property bool clickPauses: true
                    }
                    property JsonObject pomodoro: JsonObject {
                        property string squareShape: ""
                        property bool clickToggles: true
                    }
                    property JsonObject aiUsage: JsonObject {
                        property string squareShape: ""
                        // An AiPlanUsage target: "claude", "chatgpt", "antigravity:gemini"…
                        // or "auto" for the one the bar widget shows.
                        property string provider: "claude"
                        // "long" (weekly/daily/monthly) or "short" (the session window):
                        // the window the square ring shows.
                        property string squareWindow: "long"
                    }
                    property JsonObject files: JsonObject {
                        property string squareShape: ""
                        // Empty: the Downloads folder.
                        property string folder: ""
                    }
                    property JsonObject screenshots: JsonObject {
                        property string squareShape: ""
                        // Empty: where screen snips are saved, else ~/Pictures/Screenshots.
                        property string folder: ""
                    }
                    property JsonObject shelf: JsonObject {
                        property string squareShape: ""
                        // Items leave the shelf once dragged out of the panel.
                        property bool removeAfterDrag: false
                        // The phone's newest photos, screenshots and videos show up on the shelf
                        // by themselves (ii tools phone); they stay on the phone until dragged.
                        property bool phoneRecents: true
                    }
                    property JsonObject search: JsonObject {
                        property string squareShape: ""
                        // The tile's surface (square) and the bar's pill (wide);
                        // off, the magnifier's shape fills the tile's height.
                        property bool background: true
                    }
                    property JsonObject favorites: JsonObject {
                        property string squareShape: ""
                        // [{ title, url }], in the order shown.
                        property list<var> sites: []
                    }
                    property JsonObject water: JsonObject {
                        property string squareShape: ""
                        // ml per glass, for the week's total on the card.
                        property int glassMl: 250
                    }
                    property JsonObject tools: JsonObject {
                        property string squareShape: ""
                        // UtilityTools.js ids; shown in that file's order.
                        property list<string> shown: ["screenSnip", "screenRecord", "colorPicker", "wallpaper", "darkMode"]
                    }
                    property JsonObject converter: JsonObject {
                        property string squareShape: ""
                        property string category: "length"
                        property string from: "cm"
                        property string to: "in"
                    }
                    property JsonObject send: JsonObject {
                        property string squareShape: ""
                        // "kdeconnect" or "localsend".
                        property string backend: "kdeconnect"
                        // Empty: KDE Connect's active device.
                        property string kdeDevice: ""
                        property string localsendAlias: ""
                        property string localsendIp: ""
                    }
                    property JsonObject colorPicker: JsonObject {
                        property string squareShape: ""
                    }
                    property JsonObject clipboard: JsonObject {
                        property string squareShape: ""
                    }
                    property JsonObject liveDraw: JsonObject {
                        property string squareShape: ""
                    }
                }
                property string livePreviewAppId: ""
                property int livePreviewSlots: 2
                property list<var> livePreviewFrames: []
                property bool livePreviewPaintCursor: false
                property string livePreviewCaptureMode: "visible"
                property bool livePreviewFollowActiveWindow: true
                property bool showPhoneButton: false
                property bool showDividers: true
                property bool showOverviewButton: true
                property bool showTrashButton: false
                property bool showNotificationBadges: true
                property bool switchPresetsOnScroll: true
                property bool scrollCyclesWindows: true
                property bool revealCascade: true
                property string launchAnimation: "bounce"
                property string notificationAnimation: "bounce"
                property list<string> pinnedFiles: []
                property list<var> appGroups: []
                property list<string> manualOrder: []
                property list<string> order: ["pin", "app:org.kde.dolphin", "app:kitty", "runningApps", "media", "weather", "sports", "livePreview", "phone", "trash", "overview"]
            }

            property JsonObject interactions: JsonObject {
                property JsonObject scrolling: JsonObject {
                    property bool fasterTouchpadScroll: false // Enable faster scrolling with touchpad
                    property int mouseScrollDeltaThreshold: 120 // delta >= this then it gets detected as mouse scroll rather than touchpad
                    property int mouseScrollFactor: 120
                    property int touchpadScrollFactor: 450
                    property real bounceDamping: 0.3
                    property real flingFriction: 0.002
                    property real flingStopThreshold: 0.01
                    property real touchpadSensitivity: 3.75
                    property int wheelDurationMax: 400
                    property int wheelDurationMin: 200
                    property int wheelScrollAmount: 120
                    property bool touchpadKinetic: true
                    property bool uniformMouseWheel: false
                }
                property JsonObject deadPixelWorkaround: JsonObject { // Hyprland leaves out 1 pixel on the right for interactions
                    property bool enable: false
                }
                property bool desktopDoubleClick: true
                property JsonObject touchGestures: JsonObject {
                    property bool enable: true

                    // Visual
                    property bool visualFeedback: true

                    // Device/output
                    property string deviceId: "auto"
                    property string targetMonitor: "auto"
                    property string transform: "auto"
                    // A stylus is also a pointer, so pen gestures drag/resize windows at the
                    // same time. Off unless the device is picked explicitly above.
                    property bool includeStylus: false

                    // Recognition geometry
                    property int edgeWidth: 24
                    property int cornerSize: 72

                    // Recognition thresholds
                    property int minDistance: 44
                    property int commitDistance: 110
                    property int velocityThreshold: 650
                    property int directionTolerance: 35
                    property int cooldownMs: 250

                    // Safety / context
                    property bool disableInFullscreen: false
                    property bool disableInMediaMode: true

                    /**
                     * Whole-hand swipes anywhere on the screen, the touchpad gestures'
                     * counterpart for a touchscreen.
                     *
                     * A tablet has no touchpad, so the compositor's three-finger bindings
                     * are unreachable there — and the two they ship with, scratchpad in and
                     * out, are a desktop window-management idea that a tablet has no use
                     * for. These defaults put the same fingers on the things a phone puts
                     * them on instead.
                     */
                    property JsonObject multiFinger: JsonObject {
                        property bool enable: true
                        property int fingers: 3
                        /// How far the hand travels before the swipe commits.
                        property int distance: 90
                        property string swipeLeft: "workspaceNext"
                        property string swipeRight: "workspacePrev"
                        property string swipeUp: "appDrawer"
                        property string swipeDown: "sidebarRight"
                    }

                    property JsonObject bindings: JsonObject {
                        property string leftEdge: "sidebarLeft"
                        property string rightEdge: "sidebarRight"
                        property string topEdge: "cheatsheet"
                        property string bottomEdge: "overview"
                        property string topLeftCorner: "none"
                        property string topRightCorner: "none"
                        property string bottomLeftCorner: "none"
                        property string bottomRightCorner: "osk"
                    }
                }
                property JsonObject touchpadGestures: JsonObject {
                    property bool enable: true
                    property list<var> bindings: [
                        { "fingers": 4, "direction": "swipe", "kind": "hyprland", "action": "move" },
                        { "fingers": 4, "direction": "pinch", "kind": "hyprland", "action": "float" },
                        { "fingers": 3, "direction": "horizontal", "kind": "hyprland", "action": "workspace" },
                        { "fingers": 3, "direction": "up", "kind": "lua", "action": "scratchpadUp" },
                        { "fingers": 3, "direction": "down", "kind": "lua", "action": "scratchpadDown" }
                    ]
                    /// Finger travel, in touchpad pixels, that fully opens a tracked surface.
                    property int trackedDistance: 280
                }
                property JsonObject tabletButtons: JsonObject {
                    property bool enable: false
                    property list<string> aux: []
                    property list<string> pen: []
                    /// Notches per press of a fixed scroll button (repeats while held).
                    property int scrollStep: 1
                    /// Drag-to-scroll speed: 1 = one notch per 40 px of pen travel.
                    property real dragSpeed: 1.0
                    property bool invertDrag: false
                }
            }

            property JsonObject language: JsonObject {
                property string ui: "auto" // UI language. "auto" for system locale, or specific language code like "zh_CN", "en_US"
                property JsonObject translator: JsonObject {
                    property string engine: "auto" // Run `trans -list-engines` for available engines. auto should use google
                    property string targetLanguage: "auto" // Run `trans -list-all` for available languages
                    property string sourceLanguage: "auto"
                    property string defaultTargetLanguage: "auto"
                    property string defaultSourceLanguage: "auto"
                }
                property string aiModel: "gemini-3.8-flash" // Model for "Translate with AI": gemini-* (API key) or claude-* (claude CLI, Claude plan)
            }

            property JsonObject launcher: JsonObject {
                property list<string> pinnedApps: [ "microsoft.windows.explorer", "microsoft.windowsterminal_8wekyb3d8bbwe!app"]
                property JsonObject typeToSearch: JsonObject {
                    property bool enable: false
                    // "emptyWorkspace": only when the focused workspace holds no windows at all.
                    // "noFocusedWindow": also after clicking the desktop next to an open window.
                    property string trigger: "emptyWorkspace"
                    // "letters" | "alphanumeric" | "all"
                    property string keys: "all"
                }
            }

            property JsonObject light: JsonObject {
                property JsonObject night: JsonObject {
                    property bool automatic: true
                    property string from: "19:00" // Format: "HH:mm", 24-hour time
                    property string to: "06:30"   // Format: "HH:mm", 24-hour time
                    property int colorTemperature: 5000
                    property string persistManual: "always"
                }
                property JsonObject antiFlashbang: JsonObject {
                    property bool enable: false
                }
                property JsonObject darkMode: JsonObject {
                    property bool automatic: false
                    property string from: "18:00" // Format: "HH:mm", 24-hour time
                    property string to: "06:00"   // Format: "HH:mm", 24-hour time
                }
                property JsonObject gamma: JsonObject {
                    // Below the backlight minimum, brightness keys and the combined
                    // gamma/brightness slider keep dimming by lowering gamma.
                    // Turn off to drive the backlight only and leave gamma alone.
                    property bool dimBelowMinimum: true
                }
                property JsonObject keyboardBacklight: JsonObject {
                    // Switch the keyboard backlight off after a period without keyboard
                    // or pointer input, then restore the previous level on the next input.
                    // Off by default: it changes hardware state without being asked to.
                    property bool autoOff: false
                    property int timeout: 15 // Seconds of no input
                }
            }

            property JsonObject lock: JsonObject {
                property bool useHyprlock: false
                property bool launchOnStartup: false
                property JsonObject blur: JsonObject {
                    property bool enable: true
                    property real radius: 100
                    property real extraZoom: 1.1
                    property bool animateFromCorners: true
                }
                property bool centerClock: true
                property bool showLockedText: true
                property bool showWidgets: false
                property JsonObject security: JsonObject {
                    property bool unlockKeyring: true
                    property bool requirePasswordToPower: false
                    property JsonObject fingerprint: JsonObject {
                        // Default on so an existing setup with enrolled prints keeps
                        // unlocking by finger exactly as it did before the toggle existed.
                        property bool enable: true
                        property bool showIndicator: true
                        // [{ finger: "right-index-finger", label: "Trigger finger" }]
                        property list<var> labels: []
                    }
                }
                property bool materialShapeChars: true
                property string layout: "classic" // classic | neural, independent of wallpaper effects and AOD
                property JsonObject desaturate: JsonObject {
                    property bool enable: true
                    property real amount: 0.25
                }
                property JsonObject colorWash: JsonObject {
                    property bool enable: false
                    property real amount: 0.5
                }
                property JsonObject vignette: JsonObject {
                    property bool enable: true
                    property real amount: 0.3
                }
                property real centerSpacing: 20 // spacing between multiple centered widgets
                property string centerAlignment: "horizontal" // "vertical" | "horizontal"
                property JsonObject touchKeyboard: JsonObject {
                    // "auto" | "always" | "never". Auto = on in a touch-first family.
                    property string show: "auto"
                    // "text" (qwerty) or "pin" (numeric pad), for a numeric password.
                    property string mode: "text"
                }
                property bool rippleEffect: true
                property bool nowPlaying: true
                property bool sports: true
                property JsonObject islands: JsonObject {
                    property list<string> main: ["fingerprint", "password", "confirm"]
                    property list<string> left: ["battery", "capsLock", "alarm", "weather", "keyboardLayout", "keepAwake", "mode"]
                    property list<string> right: ["sleep", "power", "reboot"]
                    // What the toolbars have been asked NOT to draw. A hide
                    // list rather than a per-item switch: the islands' draw
                    // order is already a list of the same ids, so one more
                    // list is the whole of "take that one off" - which is
                    // what Edit Mode's remove badge on the lock screen writes,
                    // the same gesture the bar and the dock already had.
                    property list<string> hidden: []
                }
                property bool showAlarm: true
                property bool showWeather: true
                property JsonObject zoomAnimation: JsonObject {
                    property bool enabled: true
                    // "default" | "gnome" | "material-shape". The two named designs
                    // reuse the overview background's own animations on lock; the
                    // default keeps the legacy centre-and-zoom.
                    property string style: "default"
                }
                property JsonObject notifications: JsonObject {
                    property bool enable: true // Off by default: showing notifications on the lock screen is a privacy trade-off
                    property string position: "top_right" // "top_left" | "top_right" | "bottom_left" | "bottom_right"
                    property string privacy: "redacted" // "full" | "redacted" | "countOnly"
                    property bool onlySinceLock: true // Only show notifications that arrived while locked
                    property int maxShown: 5
                    property int zoomPercent: 100 // 50-200, step 10
                    property string defaultPolicy: "show" // "show" | "hide" — apps without an explicit rule
                    property list<string> alwaysShowApps: [] // App names, case-insensitive match
                    property list<string> neverShowApps: []
                    property JsonObject filters: JsonObject {
                        property bool skipTransient: true
                        property bool skipLowUrgency: false
                        property string criticalOverride: "full" // "full" | "none" — critical notifications bypass privacy redaction
                    }
                }
            }

            property JsonObject media: JsonObject {
                // Attempt to remove dupes (the aggregator playerctl one and browsers' native ones when there's plasma browser integration)
                property bool filterDuplicatePlayers: true
                property JsonObject nowPlaying: JsonObject {
                    property bool enable: true
                    property int duration: 2000
                    property int openDuration: 1000
                    property int closeDuration: 600
                    property int size: 100
                    property bool flyFromBar: true
                    property int flyDuration: 650
                }
                property bool showUntaggedMedia: true
                property string priorityPlayer: ""
                property bool preferMusicPlayers: false
                property bool dynamicAlbumColors: true
                property bool albumArtBlurAnimations: true
            }

            property JsonObject nabyIsland: JsonObject {
                property bool enable: false
                property string screen: ""
                property bool followCursor: false
                property bool showOsd: true
                property bool showNotifications: true
                property bool showTimers: true
                property bool showWaveform: true
                property bool sculpted: false
                property bool springPhysics: true
                property bool keptNativeTaskbar: false
            }

            property JsonObject windowsPort: JsonObject {
                property int pinsVersion: 0
                property bool taskbarHoverOnly: true
                property bool taskbarHidden: false
                property bool nativeTaskbar: false
                property bool backgroundBehindIcons: true
                property bool ownWallpaper: false
                property bool superDrag: true
                property bool panelAnimations: true
                property string panelAnimationStyle: "standard"
                property JsonObject tiling: JsonObject {
                    property bool enable: false
                    property int gapsIn: 4
                    property int gapsOut: 5
                    property bool preserveSplit: true
                    property list<string> excluded: [
                        "title:illogical-impulse Settings",
                        "title:*Welcome",
                        "title:Picture-in-Picture*",
                        "title:Picture in picture*"
                    ]
                    property bool smartSplit: false
                    property int forceSplit: 0
                    property real defaultSplitRatio: 1.0
                    property JsonObject master: JsonObject {
                        property string newStatus: "slave"
                        property bool newOnTop: false
                        property string orientation: "left"
                        property real mfact: 0.55
                    }
                    property JsonObject scrolling: JsonObject {
                        property real columnWidth: 0.5
                        property list<real> widthPresets: [1 / 3, 0.5, 2 / 3, 1]
                        property string center: "overflow"
                        property bool animate: true
                    }
                }
                property JsonObject decoration: JsonObject {
                    property string corners: "default"
                    property real activeOpacity: 1
                    property real inactiveOpacity: 1
                }
                property JsonObject binds: JsonObject {
                    property bool workspaceBackAndForth: false
                }
                property JsonObject cursor: JsonObject {
                    property int warpOnChangeWorkspace: 0
                }
                property JsonObject gameMode: JsonObject {
                    property bool enable: false
                    property bool prevTransparencyEnable: false
                    property int prevTilingGapsIn: 4
                    property int prevTilingGapsOut: 5
                }
                property JsonObject idle: JsonObject {
                    property int lock: 0
                }
                property JsonObject selfUpdate: JsonObject {
                    property bool enableCheck: false
                    property bool notify: false
                }
            }

            property JsonObject networking: JsonObject {
                property string userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/123.0.0.0 Safari/537.36"
            }

            property JsonObject notifications: JsonObject {
                property int timeout: 7000
                property string position: "top_right"
                property JsonObject forceMonitor: JsonObject {
                    property bool enable: false
                    property string name: ""
                }
                property JsonObject monitor: JsonObject {
                    property bool enable: false
                    property string name: "" // Name of the monitor to show notifications on, like "eDP-1". Find out with 'hyprctl monitors' command
                }
                property int zoomPercent: 100 // 50-200, step 10
                property bool autoDndFullscreen: true
                property JsonObject importance: JsonObject {
                    property bool enable: true
                    property list<string> priorityApps: []
                    property list<string> generalApps: []
                    property list<string> silentApps: []
                    property list<string> dndBypassApps: []
                    property bool logClassification: false
                }
            }

            property JsonObject osd: JsonObject {
                property int timeout: 1000
                property bool showBrightnessOutsideChanges: false
                property bool enable: true
                property string style: "default"
                property string position: "right"
                property int height: 500
                property bool showValues: true
                property bool hideWhenFullscreen: true
                property JsonObject indicators: JsonObject {
                    property bool volume: true
                    property bool brightness: true
                    property bool keyboardBrightness: true
                    property bool playerVolume: true
                    property bool gamma: true
                    // On/off pills. Drawn by the Dynamic Island and the connected OSD only.
                    property bool microphone: true
                    property bool capsLock: true
                    property bool numLock: true
                    // Pills sent by scripts: `qs -c ii ipc call osd pill <icon> <label> <on|off|"">`
                    property bool pills: true
                }
                property bool brightnessKeysOnly: false
                property JsonObject material: JsonObject {
                    property bool rotateShape: false
                    property bool minimal: false
                    property bool shapedValues: true
                    property bool circledShapes: true
                }
                property JsonObject tuner: JsonObject {
                    // On/off OSDs (Caps Lock, the microphone, script pills) slide along the ruler
                    // like the sliders. Off: just OFF and ON, the active one in the middle.
                    property bool toggleRuler: false
                }
            }

            property JsonObject osk: JsonObject {
                property string layout: "qwerty_full"
                property bool pinnedOnStartup: false
                property string style: "deck"
                property int heightPercent: 35
                property bool secondaryGlyphs: true
                property bool split: false
                property JsonObject autoShow: JsonObject {
                    property bool enable: true
                    property bool allowTouch: true
                    property bool allowPen: true
                    /**
                     * Whether a left click also raises the keyboard.
                     *
                     * Off, and it should stay off on any device that has a touchscreen:
                     * someone with a mouse has a keyboard, and a keyboard drawn over
                     * their text field is a nuisance rather than a feature.
                     *
                     * It exists because the alternative is a feature nobody can try. On a
                     * machine with no touch panel every other switch here is inert, and
                     * "I turned it on and nothing ever happened" is indistinguishable
                     * from a bug. This makes the pipeline demonstrable on the hardware
                     * people develop on.
                     */
                    property bool allowMouse: false
                    /**
                     * Whether mouse clicks can raise the keyboard while in desktop mode.
                     *
                     * Off by default so that mouse clicks on text fields in desktop mode
                     * never raise the keyboard even if allowMouse is enabled.
                     */
                    property bool allowMouseInDesktop: false
                    // How long after a touch a text field may claim focus and still count as touch-driven.
                    property int touchWindowMs: 1200
                    property bool hideOnPhysicalKey: true
                    property bool hideOnTouchOutside: true
                }
            }

            property JsonObject overlay: JsonObject {
                property bool openingZoomAnimation: true
                property bool darkenScreen: true
                property real clickthroughOpacity: 0.8
                property JsonObject floatingImage: JsonObject {
                    property string imageSource: "https://media.tenor.com/H5U5bJzj3oAAAAAi/kukuru.gif"
                    property real scale: 0.5
                }
                property list<string> buttons: ["crosshair", "recorder", "media", "volumeMixer", "resources", "discordVoice", "perfMonitor"]
                property JsonObject media: JsonObject {
                    property int backgroundOpacityPercentage: 100
                    property bool useGradientMask: true
                    property bool showSlider: true
                    property int lyricSize: Appearance.font.pixelSize.larger
                }
                property JsonObject discordVoice: JsonObject {
                    property int maxAvatars: 8
                    property int avatarSize: 52
                    property string participantBackground: "name"
                    property real participantBackgroundOpacity: 0.72
                    property string layoutMode: "column"
                    property bool blurEnabled: true
                    property bool autoResize: true
                    property bool speakingPulseContinuous: true
                    // Toast in the widget when someone joins or leaves your channel
                    property bool joinLeaveNotices: true
                    // Push-to-talk chip (lit while transmitting) when Discord is in PTT mode
                    property bool pttIndicator: true
                    // DM and mention toasts in the widget (Vesktop companion only)
                    property bool messageNotices: true
                    // Show the message text in those toasts, not only who sent it
                    property bool messagePreview: true
                    // Pin the overlay on screen while the bridge sees a call
                    property bool autoPin: false
                }
                property JsonObject perfMonitor: JsonObject {
                    // Steam got its MangoHud wiring once, on first run; after that the
                    // per-game switch in Settings decides.
                    property bool gamesAutoWired: false
                    // Pin the HUD on screen while a game is detected
                    property bool autoPin: false
                    property string style: "bars" // bars | graph | text
                    property string palette: "accent" // accent | container | mono
                    property bool fpsOnly: false
                    property string title: ""
                    property string footerText: ""
                    // Names shown instead of the detected models; empty = detected
                    property string cpuName: ""
                    property string gpuName: ""
                    // PCI slot of the monitored GPU, or "auto" (the discrete one)
                    property string gpuDevice: "auto"
                    property bool uppercase: true
                    property bool showIcons: false
                    property real scale: 1.0
                    property int width: 280
                    property real backgroundOpacity: 0.55
                    // Compositor blur behind the card (Hyprland's overlay layer)
                    property bool blur: false
                    // Corner the HUD snaps to: topLeft | topRight | bottomLeft | bottomRight | none (free)
                    property string anchor: "topLeft"
                    property int snapMargin: 16
                    property int updateInterval: 1000
                    // Seconds of frames behind the average and the 1% / 0.1% lows
                    property int statsWindow: 30
                    property int fpsTarget: 60
                    property bool colorCodeFps: true
                    property int hotTemp: 85
                    property bool showFps: true
                    property bool showFpsAverage: true
                    property bool showFpsLow1: true
                    property bool showFpsLow01: false
                    property bool showFrametime: true
                    property bool showFrametimeGraph: true
                    property bool showCpu: true
                    property bool showCpuUsage: true
                    property bool showCpuTemp: true
                    property bool showCpuClock: true
                    property bool showCpuPower: true
                    property bool showRam: true
                    property bool showSwap: false
                    property bool showGpu: true
                    property bool showGpuUsage: true
                    property bool showGpuTemp: true
                    property bool showGpuClock: true
                    property bool showGpuMemClock: false
                    property bool showGpuPower: true
                    property bool showGpuFan: false
                    property bool showVram: true
                    property bool showBattery: true
                    property bool showBatteryEnergy: true
                    property bool showBatteryPower: false
                    property bool showBatteryTime: false
                    property bool showDetails: true
                    property bool showProcess: true
                    property bool showResolution: true
                    property bool showDriver: true
                    property bool showSessionTime: true
                    property bool showClock: false
                    property bool showStutter: true
                    property bool showFpsCap: true
                    property bool showPowerProfile: true
                    property bool showGameMode: true
                    // Network: rates of the default route and a ping
                    property bool showNetwork: false
                    property bool showNetJitter: false
                    property bool showNetLoss: false
                    property bool showNetDown: true
                    property bool showNetUp: true
                    // Host to ping; empty = the default gateway (nothing leaves the LAN)
                    property string pingTarget: ""
                    // Numbers in the monospace font so they do not jitter as digits change
                    property bool monoNumbers: true
                    // Written into MangoHud.conf by "Set up MangoHud logging"
                    property int mangohudLogInterval: 100
                    property bool mangohudHideHud: true
                }
            }

            property JsonObject overview: JsonObject {
                property bool enable: true
                property string style: "default"
                property real scale: 0.18 // Relative to screen size
                property real rows: 2
                property real columns: 5
                property bool orderRightLeft: false
                property bool orderBottomUp: false
                property bool centerIcons: true
                property bool useAppDrawer: false
                property bool showWorkspacesOverview: false
                property bool showWindowPreviews: true
                property bool enableManualScale: false
                property real autoScaleFactor: 1.0 // Multiplier for automatic scaling (0.5 to 1.5)
                property string animationStyle: "zoom" // Options: "bounce", "smooth", "zoom", "none"
                property bool enableCascadeAnimation: true
                property bool showIcons: true
                property string cardDesign: "classic"
                property bool showOpeningAnimation: true
                property bool useWorkspaceMap: false
                property JsonObject scrollingStyle: JsonObject {
                    property string zoomStyle: "out"        // Options: in, out
                }
            }

            property JsonObject regionSelector: JsonObject {
                property JsonObject targetRegions: JsonObject {
                    property bool windows: true
                    property bool layers: false
                    property bool content: true
                    property bool showLabel: false
                    property real opacity: 0.3
                    property real contentRegionOpacity: 0.8
                    property int selectionPadding: 5
                }
                property JsonObject rect: JsonObject {
                    property bool showAimLines: true
                }
                property JsonObject circle: JsonObject {
                    property int strokeWidth: 6
                    property int padding: 10
                }
                property JsonObject annotation: JsonObject {
                    property bool useSatty: false
                    property bool enableInlineEditor: true
                    property real fillOpacity: 0.25
                    property real highlighterOpacity: 0.4
                    property int badgeStartNumber: 1
                    property int blurStrength: 24
                }
                property bool showOnlyOnFocusedMonitor: false
                property bool enableOverlay: true
                property bool copyNotification: false
            }

            property JsonObject resources: JsonObject {
                property int updateInterval: 3000
                property int historyLength: 60
                property int diskInterval: 30000
                property int gpuInterval: 3000
                property string gpuPreference: "auto"
                property string diskMount: "/"
                property bool enableDocker: true
            }

            property JsonObject tray: JsonObject {
                property bool monochromeIcons: true
                property bool showItemId: false
                property bool invertPinnedItems: true // Makes the below a whitelist for the tray and blacklist for the pinned area
                property list<var> pinnedItems: [ "Fcitx" ]
                property bool filterPassive: true
            }

            property JsonObject musicRecognition: JsonObject {
                property int timeout: 16
                property int interval: 4
            }

            property JsonObject search: JsonObject {
                property int nonAppResultDelay: 30 // This prevents lagging when typing
                property string engineBaseUrl: "https://www.google.com/search?q="
                property list<string> excludedSites: ["quora.com", "facebook.com"]
                property list<var> clipboardPins: []
                property bool clipboardPreviewPopup: false
                property bool sloppy: false // Uses levenshtein distance based scoring instead of fuzzy sort. Very weird.
                property bool spotlight: true // Super opens a Spotlight-like search; Super+Tab opens the workspaces overview without search
                property JsonObject prefix: JsonObject {
                    property bool showDefaultActionsWithoutPrefix: true
                    property string action: "/"
                    property string app: ">"
                    property string clipboard: ";"
                    property string emojis: ":"
                    property string keybinds: "<"
                    property string symbols: "*"
                    property string math: "="
                    property string shellCommand: "$"
                    property string webSearch: "?"
                    property string bluetooth: "<"
                    property string fileSearch: ","
                    property string fileContent: "'"
                    property string windowSearch: "#"
                    property string fileBrowser: "~"
                    property string translator: "@"
                    property string mediaDownloader: "!"
                    property string materialSymbols: "*"
                    property string typingTest: "^"
                    property string speedTest: "%"
                    property string ai: "&"
                }
                property JsonObject imageSearch: JsonObject {
                    property string imageSearchEngineBaseUrl: "https://lens.google.com/uploadbyurl?url="
                    property bool useCircleSelection: false
                }
                property bool enableSystemControls: true
                property bool enableMathPreview: true
                property bool showSettings: false
                property bool alwaysListApps: false
                property bool openAddress: true
                property JsonObject engineShortcuts: JsonObject {
                    property bool enable: true
                    property list<var> entries: [
                        { "trigger": "yt", "name": "YouTube", "icon": "smart_display", "url": "https://www.youtube.com/results?search_query=%s" },
                        { "trigger": "gh", "name": "GitHub", "icon": "code", "url": "https://github.com/search?q=%s" },
                        { "trigger": "w", "name": "Wikipedia", "icon": "menu_book", "url": "https://en.wikipedia.org/w/index.php?search=%s" },
                        { "trigger": "wpt", "name": "Wikipédia (pt)", "icon": "menu_book", "url": "https://pt.wikipedia.org/w/index.php?search=%s" },
                        { "trigger": "g", "name": "Google", "icon": "search", "url": "https://www.google.com/search?q=%s" },
                        { "trigger": "ddg", "name": "DuckDuckGo", "icon": "search", "url": "https://duckduckgo.com/?q=%s" },
                        { "trigger": "so", "name": "Stack Overflow", "icon": "forum", "url": "https://stackoverflow.com/search?q=%s" },
                        { "trigger": "mdn", "name": "MDN", "icon": "article", "url": "https://developer.mozilla.org/en-US/search?q=%s" },
                        { "trigger": "maps", "name": "Google Maps", "icon": "map", "url": "https://www.google.com/maps/search/%s" },
                        { "trigger": "r", "name": "Reddit", "icon": "forum", "url": "https://www.reddit.com/search/?q=%s" },
                        { "trigger": "aw", "name": "Arch Wiki", "icon": "menu_book", "url": "https://wiki.archlinux.org/index.php?search=%s" },
                        { "trigger": "nix", "name": "Nix packages", "icon": "inventory_2", "url": "https://search.nixos.org/packages?query=%s" },
                        { "trigger": "npm", "name": "npm", "icon": "deployed_code", "url": "https://www.npmjs.com/search?q=%s" },
                        { "trigger": "imdb", "name": "IMDb", "icon": "movie", "url": "https://www.imdb.com/find/?q=%s" }
                    ]
                }
                property bool levenshtein: false
                property bool frecency: true
                property real fuzzyThreshold: 0.35
                property real fuzzyRelativeCutoff: 0.35
                property JsonObject bestMatch: JsonObject {
                    // Render the top result as one prominent row with its own
                    // actions on it, and the rest as a single uniform list.
                    // A launcher's promise is that the first thing on screen is
                    // the thing you meant; showing it at the same weight as the
                    // nine rows below makes you verify that promise every time.
                    property bool enable: false
                    // Actions shown inline on the row. Four fit without turning
                    // it into a menu; the action panel still holds every one.
                    property int secondaryActions: 4
                    // Group captions are what the prominent row replaces: with
                    // one answer at the top, the rest reads better as one list.
                    property bool uniformList: true
                }
                property JsonObject typoTolerance: JsonObject {
                    // Myers bit-parallel edit distance as a last tier: it runs
                    // only when the exact and layout-corrected passes found
                    // nothing, so a typo returns the app instead of an empty
                    // list. Off by default — it changes what a miss looks like.
                    property bool enable: true
                    // 0.30 lands every case from the upstream PR's table on its
                    // target while still rejecting a query that is simply not a
                    // typo of anything. Lower widens the net.
                    property real threshold: 0.30
                    property int maxResults: 8
                    // Query typed with the wrong keyboard layout active, mapped
                    // back through the physical layout — and Cyrillic queries
                    // transliterated to Latin. Unlike the typo tier these run
                    // on every query, so they also fix a *partly* wrong query.
                    property bool keyboardLayouts: true
                }
                property JsonObject phoneApps: JsonObject {
                    property bool enable: true
                    property int maxResults: 5
                }
                property JsonObject browserSites: JsonObject {
                    property bool enable: true
                    property string profilePath: ""
                    property int maxIndexedSites: 300
                    property int maxResults: 6
                    property bool includeHistory: true
                    // Enter on an "Open tab" row focuses the browser window already
                    // showing it (only the selected tab of a window can be found).
                    property bool focusOpenTabs: true
                    property bool useLocalFavicons: true
                    property bool allowRemoteFavicons: false
                    property int refreshMinutes: 10
                }
                property JsonObject webSuggestions: JsonObject {
                    property bool enable: true
                    property string customUrl: ""
                    property int maxResults: 5
                    property int minChars: 2
                    property int debounceMs: 220
                    // Typed text leaves the machine: skip it when an installed app matches.
                    property bool onlyWithoutLocalMatch: true
                }
                property list<var> aliases: []
                property list<var> sectionOrder: [
                    {
                        "id": "suggested"
                    },
                    {
                        "id": "aliases"
                    },
                    {
                        "id": "media"
                    },
                    {
                        "id": "best"
                    },
                    {
                        "id": "shellApps"
                    },
                    {
                        "id": "apps"
                    },
                    {
                        "id": "tools"
                    },
                    {
                        "id": "phoneApps"
                    },
                    {
                        "id": "sites"
                    },
                    {
                        "id": "controls"
                    },
                    {
                        "id": "actions"
                    },
                    {
                        "id": "quicklinks"
                    },
                    {
                        "id": "textSnippets"
                    },
                    {
                        "id": "other"
                    },
                    {
                        "id": "settings"
                    },
                    {
                        "id": "files"
                    },
                    {
                        "id": "continue"
                    }
                ]
                property string fileSearchDirectory: "/home"
                property bool blurFileSearchResultPreviews: false
                property JsonObject fileSearch: JsonObject {
                    // Show files and folders from the indexed directory for a
                    // plain query, no prefix. On by default: a name typed into
                    // Search that finds no file reads as a broken search. The
                    // walk stays debounced, threaded and off the keystroke path.
                    property bool inlineResults: true
                    // One or two letters match a large share of a home directory.
                    // The walk is only worth starting once the query narrows.
                    property int minimumQueryLength: 3
                    // This caps only Search's inline preview. Every matching
                    // path is still ranked and can be opened in File Browser.
                    property int maxResults: 8
                    // Depth limits the complete traversal; 0 leaves it
                    // unbounded inside the configured search directory.
                    property int maxDepth: 0
                    // fd saturates every core by default. On a 16-core machine
                    // that measured 1351% CPU and 0.70s of CPU time for one
                    // rare-query walk, against 388% and 0.28s at four threads —
                    // a third of the work for 50ms more wall time. A background
                    // helper should not take the machine hostage.
                    property int threads: 4
                    // fd skips dotfiles by default. Including them covers the
                    // whole directory, at the cost of walking every cache and
                    // state folder a home directory accumulates.
                    property bool includeHidden: false
                    property list<string> excludedDirectories: ["node_modules", ".git", ".cache", ".venv", "__pycache__", ".cargo", ".rustup", ".npm", ".local/share/Trash"]
                }
                property JsonObject fileContent: JsonObject {
                    // ripgrep stops once this many files matched; the walk
                    // of a whole home directory never has to finish.
                    property int maxResults: 40
                    property int maxFileSizeMb: 8
                    property int minimumQueryLength: 3
                }
                property JsonObject calculator: JsonObject {
                    // A currency conversion refreshes qalc's rates at most
                    // once a day; qalc otherwise answers from months-old ones.
                    property bool updateExchangeRates: true
                    property int historyMaxItems: 30
                }
                property JsonObject fileBrowser: JsonObject {
                    // The explorer needs more room than the result-oriented
                    // panels: its file list, preview and metadata are visible
                    // at the same time. These values remain user-adjustable.
                    property int panelWidth: 1120
                    property int panelBodyHeight: 620
                }
                property JsonObject typingTest: JsonObject {
                    property string language: "english_1k"
                    // "standard" uses the curated ~1k word lists; "extended" loads
                    // the full Monkeytype sets (5k–10k words) for variety.
                    property string wordlistSize: "standard"
                    property string mode: "time"
                    // Zen without a target is free typing; guided zen keeps the
                    // generated words but drops both limits, so the test only
                    // ends when the user says so.
                    property bool zenGuided: false
                    property int time: 30
                    property int words: 50
                    property bool punctuation: false
                    property bool numbers: false
                    property bool showLiveWpm: false
                    property bool showLiveAccuracy: false
                    property bool smoothCaret: true
                    // Typing surface. fontSize is the target text size in px:
                    // the test is the hero of the panel, so it does not follow
                    // the launcher's body scale.
                    property int fontSize: 26
                    property int visibleLines: 3
                    property string caretStyle: "line" // line, block, underline, off
                    // Highlight everything but the current word at reduced
                    // emphasis, the way Monkeytype's word highlight does.
                    property bool highlightCurrentWord: false
                    property bool blindMode: false
                    // Tab restarts the test, as on Monkeytype. Off by default
                    // because Tab also walks the launcher's controls.
                    property bool quickRestart: false
                    // Finish a words/quote test on the last word without
                    // needing a trailing space.
                    property bool finishOnLastWord: true
                    property JsonObject keyboard: JsonObject {
                        property bool enable: true
                        // qwerty, qwertz, azerty, dvorak, colemak, jcuken, or "vial" for the
                        // keyboard actually plugged in, read from its own firmware.
                        property string layout: "qwerty"
                        property bool highlightNextKey: true
                        property bool fingerGuide: false
                        // Physical assignments by board UID + matrix position,
                        // shared across layers. Explicit lists keep JsonAdapter safe.
                        property list<string> fingerAssignments: []
                    }
                    property JsonObject sounds: JsonObject {
                        property bool enable: true
                        // Monkeytype pack ids, catalogued in
                        // assets/typing/sounds-manifest.json.
                        property string theme: "click1"
                        property string errorTheme: "error1"
                        property int volume: 55
                        property bool errorSound: true
                    }
                    property JsonObject history: JsonObject {
                        property bool enable: true
                        property int maxEntries: 100
                    }
                }
                property JsonObject ai: JsonObject {
                    // How the AI chat is triggered from the search:
                    // "prefix" — only via the configured prefix
                    // "suggest" — adds an "Ask AI" fallback row to the results
                    // "auto" — switches to the AI chat when the query matches nothing
                    property string trigger: "suggest"
                }
                property JsonObject speedTest: JsonObject {
                    property int duration: 10
                    property string mode: "both"
                    property string unit: "mbps"
                }
                property JsonObject modules: JsonObject {
                    property bool clipboard: true
                    property bool bluetooth: true
                    property bool translator: true
                    property bool mediaDownloader: true
                    property bool materialSymbols: true
                    property JsonObject typingTest: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject speedTest: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject emojis: JsonObject {
                        property bool enable: true
                        property string skinTone: "none"
                        property int gridColumns: 8
                        property bool showRecents: true
                        property string defaultCategory: "all"
                    }
                    property JsonObject symbols: JsonObject {
                        property bool enable: true
                        property int gridColumns: 8
                        property bool showRecents: true
                        property string defaultCategory: "all"
                    }
                    property bool windowSearch: true
                    property bool fileBrowser: true
                    property bool fileSearch: true
                    // `'` searches inside files with ripgrep.
                    property bool fileContent: true
                    // KDE Connect / LocalSend actions on file rows.
                    property JsonObject phoneShare: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject gifs: JsonObject {
                        property bool enable: true
                        // KLIPY content rating: "off", "low", "medium" or "high".
                        property string contentFilter: "medium"
                        property int columns: 4
                        property int perPage: 30
                    }
                    property JsonObject grammar: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject fonts: JsonObject {
                        property bool enable: true
                        property string sampleText: "The quick brown fox jumps over the lazy dog 0123456789"
                    }
                    property JsonObject dictionary: JsonObject {
                        property bool enable: true
                        // ISO 639 code of the dictionary to search, or "auto" to follow the shell's language.
                        property string language: "auto"
                    }
                    property bool math: true
                    property bool webSearch: true
                    property bool shellCommand: true
                    property bool systemControls: true
                    property bool shellActions: true
                    property JsonObject calendar: JsonObject {
                        property bool enable: false
                        property string source: "khal"
                        property int lookaheadDays: 14
                        property bool showDeclined: false
                        property bool allowCreate: true
                        property string defaultCalendarId: ""
                        property int defaultDurationMin: 30
                        property list<string> hiddenCalendars: []
                    }
                    property JsonObject tasks: JsonObject {
                        property bool enable: true
                        property bool showCompleted: false
                        property bool allowCreate: true
                        property string defaultList: ""
                        property int lookaheadDays: 7
                    }
                    property JsonObject timers: JsonObject {
                        property bool enable: true
                        property bool showPomodoro: true
                        property bool showStopwatch: true
                        property bool showAlarms: true
                        property list<int> quickPresets: [5, 10, 15, 25, 45, 60]
                    }
                    property JsonObject quicklinks: JsonObject {
                        property bool enable: true
                        property list<var> links: []
                        property bool copyOnEnter: false
                        property bool fetchFavicons: true
                    }
                    property JsonObject windowManagement: JsonObject {
                        property bool enable: true
                        property bool showTilingPresets: true
                        property bool showWorkspaceMoves: true
                        property bool showMonitorMoves: true
                        property int columns: 3
                    }
                    property JsonObject screenshots: JsonObject {
                        property bool enable: true
                        property int maxItems: 60
                        property bool blurPreviews: false
                    }
                    property JsonObject settingsToggles: JsonObject {
                        property bool enable: true
                        property bool showPages: true
                        property int maxInlineResults: 0
                    }
                    property JsonObject quickToggles: JsonObject {
                        property bool enable: true
                        property list<string> hidden: []
                    }
                    property JsonObject keybinds: JsonObject {
                        property bool enable: true
                        property bool includeUserBinds: true
                        property bool includeDefaultBinds: true
                    }
                    property JsonObject cheatsheet: JsonObject {
                        property bool enable: true
                        property bool commandsPanel: true
                        property bool gmailPanel: true
                    }
                    property JsonObject sports: JsonObject {
                        property bool enable: false
                        property int lookaheadHours: 72
                        property list<string> leagues: []
                    }
                    property JsonObject snippets: JsonObject {
                        property bool enable: true
                        property list<var> items: []
                    }
                    property JsonObject notes: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject processes: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject converter: JsonObject {
                        property bool enable: true
                        property string baseCurrency: "BRL"
                    }
                    property JsonObject tools: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject generators: JsonObject {
                        property bool enable: true
                    }
                }
                property JsonObject frecencyData: JsonObject {
                    property bool trackApps: true
                    property bool trackPanels: true
                    property bool trackActions: true
                }
                property JsonObject favorites: JsonObject {
                    property bool enable: true
                }
                property JsonObject resultKeybinds: JsonObject {
                    property bool enable: true
                }
                property JsonObject fallbacks: JsonObject {
                    property bool enable: true
                    property list<string> actions: ["ai", "web", "tasks", "calendar"]
                }
                property JsonObject history: JsonObject {
                    property bool enable: true
                    property int maxItems: 50
                }
                property list<var> keybindings: [
                    {
                        actionId: "actions",
                        shortcut: "Ctrl+K"
                    },
                    {
                        actionId: "favorite",
                        shortcut: "Ctrl+P"
                    },
                    {
                        actionId: "historyPrevious",
                        shortcut: "Up"
                    },
                    {
                        actionId: "historyNext",
                        shortcut: "Down"
                    },
                    {
                        actionId: "secondary",
                        shortcut: "Ctrl+Enter"
                    },
                    {
                        actionId: "copy",
                        shortcut: "Ctrl+C"
                    },
                    {
                        actionId: "save",
                        shortcut: "Ctrl+S"
                    },
                    {
                        actionId: "edit",
                        shortcut: "Ctrl+E"
                    },
                    {
                        actionId: "ocr",
                        shortcut: "Ctrl+O"
                    },
                    {
                        actionId: "create",
                        shortcut: "Ctrl+N"
                    },
                    {
                        actionId: "copyDispatch",
                        shortcut: "Ctrl+Shift+K"
                    },
                    {
                        actionId: "delete",
                        shortcut: "Shift+Delete"
                    },
                    {
                        actionId: "section",
                        shortcut: "Tab"
                    },
                    {
                        actionId: "select",
                        shortcut: "Ctrl+Space"
                    },
                    {
                        actionId: "cut",
                        shortcut: "Ctrl+X"
                    },
                    {
                        actionId: "paste",
                        shortcut: "Ctrl+V"
                    },
                    {
                        actionId: "createFolder",
                        shortcut: "Ctrl+Shift+N"
                    },
                    {
                        actionId: "duplicate",
                        shortcut: "Ctrl+D"
                    },
                    {
                        actionId: "toggleHidden",
                        shortcut: "Ctrl+H"
                    },
                    {
                        actionId: "refresh",
                        shortcut: "Ctrl+R"
                    },
                    {
                        actionId: "stageCopy",
                        shortcut: "Ctrl+Shift+C"
                    },
                    {
                        actionId: "sortFiles",
                        shortcut: "Ctrl+Shift+S"
                    },
                    {
                        actionId: "goHome",
                        shortcut: "Ctrl+Home"
                    },
                    {
                        actionId: "forward",
                        shortcut: "Alt+Right"
                    }
                ]
                property JsonObject appearance: JsonObject {
                    property bool accentPanels: true
                    property real accentStrength: 0.12
                    property bool showKeyHints: true
                    property bool showKeyHintBar: true
                    // "classic": the original rows. "expressive": Material 3
                    // Expressive rows — shape-backed icons that morph on
                    // selection, title-face names, tonal selection.
                    property string resultsStyle: "classic"
                    property int panelWidth: 860
                    property int panelBodyHeight: 420
                }
                property JsonObject clipboard: JsonObject {
                    property int panelWidth: 860
                    property real listColumnRatio: 0.40
                    property bool showMetadata: true
                    property int imageHeight: 200
                    property int previewFontSize: 12
                    property bool enableSloppySearch: false
                    property JsonObject autoDelete: JsonObject {
                        property bool enable: false
                        property int retentionDays: 30
                        property bool wipeOnShutdown: false
                    }
                    property JsonObject detectors: JsonObject {
                        property bool hexColor: true
                        property bool url: true
                        property bool email: true
                        property bool phone: true
                        property bool json: true
                        property bool filePath: true
                        property bool markdown: true
                        property bool number: true
                        property bool multiline: true
                    }
                }
                property JsonObject nowPlaying: JsonObject {
                    property bool enable: false
                    property bool showInlineControls: true
                    property bool tintFromArtwork: false
                    property bool showPlayerName: true
                }
                property bool showNowPlayingBubble: nowPlaying.enable
                property string connectStyle: "connect"  // Search rendered as embedded drop in Connect Mode
                property int baseWidth: 580
                property int baseHeight: 500
                property string positionStyle: "default"
                property real centerVerticalRatio: 0.3
                property JsonObject suggestions: JsonObject {
                    property bool enable: false
                    // Applies only to the "Suggestions" strip below — every
                    // other idle category shows in full, the same way its
                    // real-search counterpart does.
                    property int maxSuggestionsPerSection: 5
                    property bool showFrecency: true
                    property bool showCommands: false
                    property bool showApps: true
                    property bool showAliases: true
                    property bool showToggles: true
                    property bool showPanels: true
                    property bool showQuicklinks: true
                }
            }

            property JsonObject sidebar: JsonObject {
                property bool keepRightSidebarLoaded: true
                property list<string> sectionOrder: ["banner", "sliders", "quickToggles", "media", "notifications", "bottom"]
                property bool banner: false
                property string bannerImage: ""
                property real bannerFocusX: 0.5
                property real bannerFocusY: 0.5
                property bool bottomGroup: true
                property bool mediaPlayer: false
                property JsonObject media: JsonObject {
                    property bool enable: false
                    property bool artColors: false
                    property string artShape: "Oval"
                    property bool shapeArt: false
                    property bool blurredBackground: false
                    property bool showLyrics: false
                }
                property JsonObject translator: JsonObject {
                    property bool enable: false
                    property int delay: 300 // Delay before sending request. Reduces (potential) rate limits and lag.
                }
                property JsonObject ai: JsonObject {
                    property bool textFadeIn: false
                    property string density: "comfortable" // comfortable | compact
                    property bool showTimestamps: false
                    property bool showResponseTime: false
                    property bool showAnswerModel: true
                    property string thinkingDefault: ""
                    property string activityDefault: "auto" // auto | expanded | collapsed
                    property bool autoScroll: true
                    property bool reducedMotion: false
                    property list<string> pinnedModels: []
                    property string sendKey: "enter" // enter | ctrlEnter
                    property bool renderMarkdown: true
                    property bool renderLatex: true
                    property bool codeWrap: false
                    property bool codeLineNumbers: true
                    property bool collapseLongAnswers: true
                    property list<string> barKeys: ["keys", "advanced", "sessions", "newChat"]
                    property string greeting: ""
                    property bool emptyStateKeys: true
                    property bool soundOnAnswer: false
                }
                property JsonObject booru: JsonObject {
                    property bool allowNsfw: false
                    property string defaultProvider: "yandere"
                    property int limit: 20
                    property JsonObject zerochan: JsonObject {
                        property string username: "[unset]"
                    }
                }
                property JsonObject cornerOpen: JsonObject {
                    property bool enable: true
                    property bool bottom: false
                    property bool valueScroll: true
                    property bool clickless: false
                    property int cornerRegionWidth: 250
                    property int cornerRegionHeight: 5
                    property bool visualize: false
                    property bool clicklessCornerEnd: !Platform.isWindows
                    property int clicklessCornerVerticalOffset: 1
                    property string bottomLeftAction: "sidebarLeftOpen"
                    property string bottomRightAction: "sidebarRightOpen"
                }

                property JsonObject quickToggles: JsonObject {
                    property string style: "android" // Options: classic, android
                    property JsonObject android: JsonObject {
                        property int columns: 5
                        property list<var> toggles: [
                            { "size": 2, "type": "network" },
                            { "size": 2, "type": "bluetooth"  },
                            { "size": 1, "type": "idleInhibitor" },
                            { "size": 1, "type": "mic" },
                            { "size": 2, "type": "audio" },
                            { "size": 2, "type": "nightLight" }
                        ]
                        property int layoutVersion: 2
                        property list<var> pages: [[
                                {
                                    "id": "brightnessSlider",
                                    "sizeH": 1,
                                    "sizeW": 4,
                                    "type": "brightnessSlider"
                                },
                                {
                                    "id": "volumeSlider",
                                    "sizeH": 1,
                                    "sizeW": 4,
                                    "type": "volumeSlider"
                                },
                                {
                                    "id": "network",
                                    "sizeH": 1,
                                    "sizeW": 2,
                                    "type": "network"
                                },
                                {
                                    "id": "bluetooth",
                                    "sizeH": 1,
                                    "sizeW": 2,
                                    "type": "bluetooth"
                                },
                                {
                                    "id": "mic",
                                    "sizeH": 1,
                                    "sizeW": 2,
                                    "type": "mic"
                                },
                                {
                                    "id": "audio",
                                    "sizeH": 1,
                                    "sizeW": 2,
                                    "type": "audio"
                                },
                                {
                                    "id": "nightLight",
                                    "sizeH": 1,
                                    "sizeW": 2,
                                    "type": "nightLight"
                                },
                                {
                                    "id": "darkMode",
                                    "sizeH": 1,
                                    "sizeW": 2,
                                    "type": "darkMode"
                                }
                            ]]
                    }
                    property bool expressive: false
                    property bool useThreeWaySliders: true
                    property JsonObject classic: JsonObject {
                        // Order matters: it is the order the toggles appear in.
                        property list<var> toggles: ["network", "bluetooth", "vpn", "tailscale", "nightLight", "gameMode", "idleInhibitor", "modes", "easyEffects", "cloudflareWarp", "keyboardBacklight"]
                    }
                    property JsonObject androidTablet: JsonObject {
                        property int columns: 4
                        property int layoutVersion: 2
                        property list<var> pages: []
                    }
                }

                property JsonObject quickSliders: JsonObject {
                    property bool enable: false
                    property bool showMic: false
                    property bool showVolume: true
                    property bool showBrightness: true
                    property bool vertical: false
                    property bool showGamma: true
                }
                property JsonObject dashboardHeader: JsonObject {
                    // "custom" was never a value SidebarDashboardContent.qml checks for —
                    // it only branches on "user_profile" | "distro" | "none" (falling through
                    // to nothing rendered otherwise). The real default renders the profile
                    // picture/uptime row, so this now matches "user_profile".
                    property string profileImageType: "user_profile" // "user_profile", "distro", "none"
                    property string profileImagePath: Directories.userProfileImagePath
                    // Independent from userProfile.avatarShape: the sidebar avatar is
                    // shaped on its own so the settings/general avatar can differ.
                    property string avatarShape: "Cookie9Sided"
                    property string textMode: "username" // "username", "uptime", "none", "custom"
                    property string customText: ""
                    property string buttonsDesign: "circles" // "default", "circles"
                }
                property JsonObject dashboardSubHeader: JsonObject {
                    property string greetingSubtextMode: "uptime"  // "uptime", "custom", "none"
                    property string customText: ""
                }
                property string position: "default"
                property string sidebarStyle: "default" // "default" | "connect"
                property string dashboardStyle: "sidebar" // "sidebar" | "controlCenter"
                property bool dashboardEnabled: true
                property JsonObject tabletShade: JsonObject {
                    // Height of the strip at the very top that starts the pull-down. It sits
                    // above the bar on the Overlay layer, so whatever it covers stops being
                    // clickable — raise it for an easier grab, lower it to keep the bar usable.
                    property int edgeDragHeight: 8
                    // The tablet shade blurs a screencopy of the desktop so the blur can ramp
                    // with the drag. Off = one frozen frame per open (cheap, no feedback);
                    // on = continuous capture, which also re-captures the shade's own output.
                    property bool liveBackdrop: false
                }
                property bool keepLeftSidebarLoaded: true
                property bool dashboardEntranceAnimations: false
                property bool volumeDialogMediaWidget: true
            }

            property JsonObject custom: JsonObject {
                property string distroIcon: ""
                property bool colorizeIcon: true
                property string iconColor: "onLayer0"
                property string iconsPath: ""
            }

            property JsonObject screenRecord: JsonObject {
                property string savePath: Directories.videos.replace(/^file:\/\/(\/(?=[A-Za-z]:))?/, "") // strip "file://"
                property bool systemAudio: Platform.isWindows
                property bool microphone: false
                property string service: "wf-recorder"
                property bool useGpu: true
                property string codec: "auto"
                property string resolution: "native"
                property string quality: "balanced"
                property int framerate: 60
                property string frameSync: "cfr"
                property bool recordAudio: false
                property bool useToolbar: false
                property string format: "mp4"
                property string mode: "fullscreen"
                property bool recordMic: false
                property string micDevice: ""
                property int countdown: 0
                property bool showNotifications: true
                property bool showEditPrompt: true
                property bool openInLosslessCut: false
                property JsonObject gsr: JsonObject {
                    // Video codec passed to -k: "auto" | "h264" | "hevc" | "hevc_hdr" | "hevc_10bit" |
                    // "av1" | "av1_hdr" | "av1_10bit" | "vp8" | "vp9"
                    property string codec: "auto"
                    // Quality preset passed to -q when bitrateMode !== "cbr":
                    // "medium" | "high" | "very_high" | "ultra"
                    property string quality: "very_high"
                    // Bitrate mode passed to -bm: "auto" | "qp" | "vbr" | "cbr"
                    property string bitrateMode: "auto"
                    // Constant bitrate in kbps passed to -q when bitrateMode === "cbr"
                    property int cbrBitrateKbps: 15000
                    // Color range passed to -cr: "limited" | "full"
                    property string colorRange: "limited"
                    // Pixel format passed to -pixfmt: "yuv420" | "yuv444"
                    property string pixelFormat: "yuv420"
                    // Encoder tune passed to -tune: "performance" | "quality"
                    property string tune: "performance"
                    // Audio codec passed to -ac: "opus" | "aac" | "flac" | "mp3"
                    property string audioCodec: "opus"
                    // Audio bitrate in kbps passed to -ab (0 = encoder default)
                    property int audioBitrate: 0
                    // When both desktop audio and mic are enabled: true merges into one track via "|",
                    // false records separate audio tracks (-a ... -a ...).
                    property bool mergeAudioTracks: true
                    // Record mouse cursor (-cursor yes|no)
                    property bool recordCursor: true
                    // Keyframe interval in seconds (-keyint)
                    property real keyint: 2.0
                    // Allow fallback to CPU encoding if GPU encoding fails (-fallback-cpu-encoding)
                    property bool fallbackCpuEncoding: true
                    // Low-power hardware encoding mode (-low-power)
                    property bool lowPower: false
                    // Capture source: "auto" (Hyprland monitor/region via KMS) | "portal" (xdg-desktop-portal)
                    property string captureSource: "auto"
                    // Reuse previous Wayland portal session token (-restore-portal-session)
                    property bool restorePortalSession: true
                }
                property JsonObject keypress: JsonObject {
                    // The persistent default applied to every new recording; the
                    // recording indicator can override it for one clip.
                    property bool showWhileRecording: false
                    // "top" | "topLeft" | "topRight" | "bottom" | "bottomLeft" | "bottomRight"
                    property string position: "bottom"
                    property int marginH: 32
                    property int marginV: 96
                    property int hideDelayMs: 2500
                    property int maxKeys: 5
                    property real scale: 1.0
                    property bool showMouseButtons: false
                    property bool onlyShortcuts: false
                    property bool mergeTyping: true
                }
            }

            property JsonObject screenSnip: JsonObject {
                property string savePath: "" // only copy to clipboard when empty
                property bool saveToFolder: Platform.isWindows
            }

            property JsonObject sounds: JsonObject {
                property bool battery: false
                property bool pomodoro: false
                property string theme: "freedesktop"
                property bool enable: true
                property int volume: 100
                property bool monoAudio: false
                property bool notifications: true
                property bool volumeChange: true
                property bool screenshot: true
                property bool timer: true
                property bool alarm: true
                property bool session: false
                property bool devices: true
                property bool lock: false
                property bool alarmFadeIn: false
                property int alarmFadeInSeconds: 30
                property string notificationDefaultPolicy: "play" // "play" | "mute"
                property list<string> alwaysPlayApps: []
                property list<string> neverPlayApps: []
                property JsonObject custom: JsonObject {
                    property string notifications: ""
                    property string volumeChange: ""
                    property string battery: ""
                    property string screenshot: ""
                    property string pomodoro: ""
                    property string timer: ""
                    property string alarm: ""
                    property string session: ""
                    property string devices: ""
                    property string lock: ""
                }
            }

            property JsonObject time: JsonObject {
                // https://doc.qt.io/qt-6/qtime.html#toString
                property string format: "hh:mm"
                property bool showDate: true
                property string shortDateFormat: "dd/MM"
                property string dateWithYearFormat: "dd/MM/yyyy"
                property string dateFormat: "ddd, dd/MM"
                property JsonObject pomodoro: JsonObject {
                    property int breakTime: 300
                    property int cyclesBeforeLongBreak: 4
                    property int focus: 1500
                    property int longBreak: 900
                    property bool notify: true
                }
                property bool secondPrecision: false
                property string secondsFormat: "ss"
                property string longDateFormat: "dd/MM/yyyy"
                property int firstDayOfWeek: 6 // 0: Monday, 1: Tuesday, 2: Wednesday, 3: Thursday, 4: Friday, 5: Saturday, 6: Sunday
                property JsonObject timer: JsonObject {
                    property bool notify: true
                    property list<var> presets: [60, 300, 600, 900, 1800, 3600] // seconds
                }
                property list<var> worldClocks: []
                property JsonObject alarms: JsonObject {
                    property bool useFullscreenPopup: false
                    property bool showAnalogClock: true
                    property bool showWorldClocks: true
                    property bool showAlarmsSection: true
                    property int snoozeMinutes: 9
                    property int autoSilenceMinutes: 5 // 0 keeps ringing until dismissed
                    // An alarm whose minute passed while the shell was not looking
                    // (suspend, crash, restart) still rings if it is at most this late;
                    // older ones are reported as missed instead.
                    property int catchUpMinutes: 10
                    // Program a systemd user timer with WakeSystem=true so a suspended
                    // machine wakes up shortly before the next alarm.
                    property bool wakeFromSuspend: true
                    property int wakeLeadSeconds: 90
                    // The bar and the island show the next alarm this many minutes ahead.
                    property int upcomingMinutes: 60
                    property bool showUpcoming: true
                }
            }

            property JsonObject updates: JsonObject {
                property bool enableCheck: false
                property int checkInterval: 120 // minutes
                property int adviseUpdateThreshold: 75 // packages
                property int stronglyAdviseUpdateThreshold: 200 // packages
            }
            
            property JsonObject wallpaperSelector: JsonObject {
                property bool useSystemFileDialog: false
                property string style: "grid"
                property bool showBlurBackground: false
                property bool showHomePath: true
                property string userPath: ""
                property string liveWallpapersPath: ""
                property string wppFolder: `${FileUtils.trimFileProtocol(Directories.home)}/Downloads/Wpp`
                property string wppSpicyFolder: `${FileUtils.trimFileProtocol(Directories.home)}/Downloads/Wpp_spicy`
                property bool showSearchbar: true
                property int columns: 4
                property bool closeAfterSelection: true
                property int changeInterval: 0
                property string sortMode: "time"
                property string wallhavenApiKey: ""
                property string wallhavenCategories: "111"
                property string wallhavenPurity: "100"
                property string wallhavenSorting: "relevance"
                property string wallhavenOrder: "desc"
                property string wallhavenRatios: ""
                property string wallhavenColors: ""
                property string wallhavenQuery: ""
                property string wallhavenTopRange: "1y"
                property list<var> directories: []
                property bool useCustomDefaultPath: false
                property string customDefaultPath: FileUtils.trimFileProtocol(`${Directories.pictures}/Wallpapers`)
                property string sortField: "modified"
                property bool sortReversed: false
            }
            
            property JsonObject welcome: JsonObject {
                property bool showAtLogin: false
            }

            property JsonObject windows: JsonObject {
                property bool showTitlebar: true // Client-side decoration for shell apps
                property bool centerTitle: true
            }

            property JsonObject hacks: JsonObject {
                property int arbitraryRaceConditionDelay: 20 // milliseconds
            }

            property JsonObject workSafety: JsonObject {
                property JsonObject enable: JsonObject {
                    property bool wallpaper: false
                    property bool clipboard: false
                }
                property JsonObject triggerCondition: JsonObject {
                    property list<string> networkNameKeywords: ["airport", "cafe", "college", "company", "eduroam", "free", "guest", "public", "school", "university"]
                    property list<string> fileKeywords: ["anime", "booru", "ecchi", "hentai", "yande.re", "konachan", "breast", "nipples", "pussy", "nsfw", "spoiler", "girl"]
                    property list<string> linkKeywords: ["hentai", "porn", "sukebei", "hitomi.la", "rule34", "gelbooru", "fanbox", "dlsite"]
                }
            }

            property JsonObject waffles: JsonObject {
                // Some spots are kinda janky/awkward. Setting the following to
                // false will make (some) stuff also be like that for accuracy. 
                // Example: the right-click menu of the Start button
                property JsonObject tweaks: JsonObject {
                    property bool switchHandlePositionFix: true
                    property bool smootherMenuAnimations: true
                    property bool smootherSearchBar: true
                }
                property JsonObject bar: JsonObject {
                    property bool bottom: true
                    property bool leftAlignApps: false
                }
                property JsonObject actionCenter: JsonObject {
                    property list<string> toggles: [ "network", "bluetooth", "easyEffects", "powerProfile", "idleInhibitor", "nightLight", "darkMode", "antiFlashbang", "cloudflareWarp", "mic", "musicRecognition", "notifications", "onScreenKeyboard", "gameMode", "screenSnip", "colorPicker" ]
                }
                property JsonObject calendar: JsonObject {
                    property bool force2CharDayOfWeek: true
                }
            }
            property int configVersion: 0
            property JsonObject tablet: JsonObject {
                /**
                 * The workspace the Home button lands on. 0 means the lowest ordinary
                 * workspace of whichever monitor Home was pressed on.
                 *
                 * Home has to be the same place every time: the home screen's icons are
                 * stored per workspace, so "any empty workspace" shows a blank screen and
                 * leaves the arrangement on the workspace it was made on.
                 */
                property int homeWorkspace: 0

                property JsonObject dock: JsonObject {
                    // The taskbar is a real layer-shell reservation by default. It can be
                    // released only when the user deliberately prefers overlay behaviour.
                    property bool reserveSpace: true
                    property int height: 96
                    property int iconSize: 48
                    property bool showAppRow: true
                    /**
                     * Whether the launcher row gets out of the way once the workspace
                     * has a window on it.
                     *
                     * Off by default, because the reference product's taskbar is
                     * persistent: on a Pixel Tablet the row of apps is there whether or
                     * not something is open, and it is how you switch apps without going
                     * through Recents. Hiding it made the dock look broken instead of
                     * calm — the icons and the drawer button simply stopped existing the
                     * moment anything was running, with nothing on screen saying why.
                     * It stays available for people who want the home screen bare.
                     */
                    property bool autoHideOnOccupiedWorkspace: false
                    property bool keepNavigationVisible: true
                    property bool showNavigation: true
                    property list<string> navigationOrder: ["back", "home", "recents"]
                    property bool showRunningApps: true
                    /// How many running apps the dock shows beside the pinned ones. 0 fits
                    /// as many as the free space between the search pill and the navigation
                    /// pill allows, which is what a dock on a wide screen should do.
                    property int maximumRecents: 0
                    property bool showAppDrawerButton: true
                    // A search pill on the left of the dock, styled like the desktop's
                    // Android search widget. It opens the app drawer with the field already
                    // focused rather than searching anything itself.
                    property bool showSearchBar: true
                    property int searchBarWidth: 320
                    // "extended" is the Android pill; "compact" collapses it to a single
                    // circular button the size of a dock icon, for people who want the row
                    // to be apps and nothing else.
                    property string searchBarStyle: "extended"
                    // Either end of the pill is a button the user picks. "none" hides it,
                    // "search" and "apps" open the drawer on its search and its grid, and
                    // "tool:<id>" opens the drawer straight into one of the search panels
                    // (see SearchPanelRegistry) — "tool:clipboard" being the obvious one.
                    property string searchLeadingAction: "search"
                    property string searchTrailingAction: "apps"
                    /// Empty means the translated default, "Search".
                    property string searchPlaceholder: ""
                    property bool showAppDividers: true
                    // Circular arrows at either end of the dock, for moving between home
                    // screens without a swipe. On a laptop with a touchscreen the swipe is
                    // the only way there, and it needs bare wallpaper to start on.
                    property bool showWorkspaceArrows: true
                    property bool showPageCounter: true
                    property bool hidePageCounterOnOccupiedWorkspace: true
                    property bool compactWhenPageCounterHidden: true

                    /**
                     * Whether the dock has a surface of its own.
                     *
                     * "none"        — Android's home screen: icons straight on the wallpaper,
                     *                 outlined so they read against whatever is behind them.
                     * "translucent" — a shelf, dimmed by `backgroundOpacity`.
                     * "solid"       — an opaque shelf, like a Windows taskbar. Opaque even
                     *                 when the theme's own layer 0 is translucent, since a
                     *                 solid bar is the whole point of choosing this.
                     *
                     * The glyph outlines go with the surface: on a colour we chose they are
                     * a halo, so the two are decided together rather than mixed.
                     */
                    property string backgroundStyle: "none"
                    /// An inset rounded slab rather than a bar reaching the screen edges.
                    property bool backgroundFloating: false
                    /// Percent. Only read by "translucent".
                    property int backgroundOpacity: 75

                    /**
                     * What tapping an app that is already running does.
                     *
                     * "focus"  — raise the window, and switch to its workspace if it is on
                     *            another one. This is what a taskbar does everywhere, and
                     *            what the running dot under the icon promises.
                     * "launch" — always start another copy, which is what this dock used to
                     *            do unconditionally.
                     *
                     * With "focus", a second app window is still one gesture away: a double
                     * tap launches, and so does the long-press menu's "Open".
                     */
                    property string appTapAction: "focus"
                    /// Milliseconds within which a second tap on a dock icon means "another
                    /// window", not "focus again". 0 turns the double tap off entirely.
                    property int doubleTapLaunchMs: 320
                }

                /**
                 * The Recents surface — what was I just doing.
                 *
                 * "list" is a continuous row of cards you scrub sideways, which is what
                 * Android does and what this surface is. "grid" pages through four windows
                 * at a time: a genuinely better answer on a very large screen, but the wrong
                 * default, because a page is a unit the user has to reason about and Recents
                 * has no units — it has an order.
                 */
                property JsonObject recents: JsonObject {
                    property string layout: "list"
                    property int gridColumns: 2
                    property int gridRows: 2
                    /// Screenshot and Split under the card in the middle of the view, as
                    /// Android shows them. Off reclaims the strip for taller cards; the same
                    /// actions stay in the card's own menu either way.
                    property bool showCardActions: true
                    /// How opaque the backdrop behind the cards is, in percent, over an
                    /// opaque base — so the number means what it says. The windows
                    /// underneath stay faintly part of the transition rather than being
                    /// replaced by a flat colour, which is why this is not simply 100.
                    property int backdropOpacity: 82
                }

                /**
                 * What the Back button and the back gesture do once no shell surface is left
                 * to close.
                 *
                 * Android's Back is a key the focused application interprets. There is no
                 * such key on a Linux desktop, so the closest equivalent is sent instead —
                 * Alt+Left is browser and file-manager back, and it is what most toolkits
                 * map their own back action to.
                 */
                property JsonObject navigation: JsonObject {
                    /// Send the key at all. Off keeps Back inert on a bare home screen.
                    property bool sendBackKeyToApps: true
                    /// "alt_left" | "escape" | "backspace" | "browser_back" | "custom".
                    property string backKey: "alt_left"
                    /// Only read by "custom": Hyprland mods and key, e.g. "CTRL" / "bracketleft".
                    property string customBackMods: ""
                    property string customBackKey: ""
                }

                /**
                 * Windows as a tablet expects them: floating by default, with touch handles
                 * to move and resize them, because Hyprland's own move and resize are
                 * pointer-drag bindings a finger cannot reach.
                 */
                property JsonObject windows: JsonObject {
                    /// "off" | "all" | "keepDialogs". "keepDialogs" leaves anything the
                    /// compositor already floated where it put itself — an application's own
                    /// dialog knows its size and position better than a placement rule does.
                    property string floatMode: "off"
                    /// Percent of the monitor's usable area a newly floated window takes.
                    property int floatWidthPercent: 62
                    property int floatHeightPercent: 68
                    /// Cascade each new window down and right of the last, so a second window
                    /// does not land exactly on the first.
                    property bool cascade: true
                    /// App IDs that keep the compositor's own behaviour. Matched
                    /// case-insensitively against the Hyprland class.
                    property list<string> exclusions: ["quickshell"]
                    /// A title bar over the focused floating window with drag, resize,
                    /// fullscreen and close targets sized for a finger.
                    property bool touchControls: true
                    property int touchControlsHeight: 40
                    /// Between two tiled windows, a handle that resizes them and opens quick
                    /// actions, like the divider in Android's split screen. Hyprland keeps the
                    /// gutter at least splitHandleWidth + 2 × splitHandleSpacing wide, so the
                    /// pill never touches a window.
                    property bool splitHandles: true
                    /// The pill's width, px.
                    property int splitHandleWidth: 12
                    /// Air between the pill and the windows on either side of it, px.
                    property int splitHandleSpacing: 4
                }

                /**
                 * A small always-present circle, draggable anywhere, that opens a sheet of
                 * large quick actions.
                 *
                 * The gap it fills: a tablet held in two hands can reach one thing reliably,
                 * and everything this shell can do is otherwise behind an edge gesture, a
                 * keybind or a surface that first has to be summoned. Several of those —
                 * float this window, make it fullscreen, bring up the keyboard — are one tap
                 * on Android and a keyboard shortcut here. The bubble is the one control
                 * that is always where the user left it, including over a fullscreen app,
                 * which is exactly when the edge gestures are least reachable.
                 */
                property JsonObject bubble: JsonObject {
                    property bool enable: true
                    /// Stay on top of fullscreen windows. Off puts it below them, which is
                    /// what a normal overlay does and what a video player would prefer.
                    property bool showOverFullscreen: true
                    /// Diameter, px.
                    property int size: 56
                    /// Percent, when the sheet is closed and nothing has touched it lately.
                    property int idleOpacity: 65
                    /// Seconds of no interaction before it fades to idleOpacity. 0 never fades.
                    property int idleAfterSeconds: 4
                    /// Snap to the nearest side edge when released, as a chat head does.
                    property bool snapToEdge: true
                    /**
                     * Which actions the sheet offers, in order.
                     *
                     * Ids come from `ShellActionRegistry` — the same catalogue the gesture
                     * bindings and the search use — so the bubble adds a way to reach the
                     * shell's actions rather than a second list of them to keep in step.
                     * "none" leaves the slot empty.
                     */
                    property list<string> actions: [
                        // Live draw leads: it is marked prominent in the registry, so it
                        // is the wide bar at the top of the sheet rather than one square
                        // among eight. A pen comes out mid-thought and the control for it
                        // has to be the one that cannot be missed.
                        "liveDraw", "osk", "toggleFloating", "toggleFullscreen", "regionScreenshot", "sidebarRight", "recents", "appDrawer"]
                }

                /**
                 * The shell behaving as though a pen, not a mouse, is the pointer.
                 *
                 * Off by default: it changes the system cursor for the whole session,
                 * which is not something to do to somebody who never asked.
                 *
                 * No OpenTabletDriver configuration is involved, and that is deliberate.
                 * OTD passes the barrel buttons through as ordinary `BTN_STYLUS` and
                 * `BTN_STYLUS2` on the tablet device, which the keyboard's helper daemon
                 * already watches — so the buttons are bound here, in one place, rather
                 * than by writing key combinations into OTD's settings and binding those
                 * combinations again in Hyprland. Three files that have to agree is three
                 * files that can disagree, and opening OTD's own UI would break it.
                 */
                property JsonObject pen: JsonObject {
                    property bool enable: false
                    /// Swap the pointer for the current cursor theme's own pencil.
                    property bool cursor: true
                    /// Blank means "whatever XCURSOR_THEME says".
                    property string cursorTheme: ""
                    /// Smaller than a normal pointer, because a nib is a point.
                    property int cursorSize: 20
                    /**
                     * What each barrel button does, in order, as action ids from
                     * ShellActionRegistry — plus "dragWindow", which is handled by pen
                     * mode itself because it means something for as long as the button is
                     * held rather than once when it is pressed.
                     */
                    property list<string> buttons: ["dragWindow", "back"]
                }

                /**
                 * Drawing on the screen with a pen, over whatever is on it.
                 *
                 * The palette is a list of colours rather than theme tokens on purpose,
                 * and it is the one place in this shell where a literal colour is the
                 * right answer: these are pigment, not chrome. Ink that recoloured itself
                 * when the wallpaper changed would be ink you could not rely on, and a
                 * drawing done in red is a drawing done in red.
                 */
                property JsonObject liveDraw: JsonObject {
                    property bool enable: true
                    /// Nominal stroke width in px, before pressure scales it.
                    property int width: 4
                    /// Whether a stylus's pressure varies the stroke width. Ignored by
                    /// devices that do not report it — a finger draws an even line.
                    property bool pressure: true
                    /// How much the input filter smooths, 0–95. Higher is steadier and
                    /// lags further behind the tip; 0 draws the raw samples, tremble and
                    /// all.
                    property int smoothing: 55
                    property list<string> palette: ["#ffffff", "#111111", "#e53935", "#fb8c00", "#fdd835", "#43a047", "#1e88e5", "#8e24aa"]
                    /**
                     * Whether the ink slides with the workspace it belongs to.
                     *
                     * The sheets are per workspace, so switching already swaps which one
                     * is painted — this is about *how*. With it on, the outgoing sheet
                     * leaves and the incoming one arrives alongside the windows, but
                     * travelling slightly less far, so the ink reads as sitting a little
                     * behind the glass rather than being stuck to it.
                     *
                     * Costs one extra canvas for the length of the transition, and only
                     * when at least one of the two sheets has something on it.
                     */
                    property bool workspaceParallax: true
                }

                /**
                 * What the tablet becomes when it is charging and nobody is using it: an
                 * ambient clock, weather and now-playing display, readable across a room.
                 *
                 * The Pixel Tablet does this when docked. "Docked" is not something this
                 * shell can know, so charging is the proxy — it is the state where the
                 * device is parked rather than in your hands.
                 */
                property JsonObject hubMode: JsonObject {
                    property bool enable: false
                    property bool requireCharging: true
                    /// Seconds of no input before it takes over.
                    property int idleSeconds: 120
                    /// Never interrupt something being watched.
                    property bool pauseWhilePlaying: true
                }

                property JsonObject gestures: JsonObject {
                    /**
                     * What swiping in from the left and right edges does.
                     *
                     * "back"     — both edges go back, as on Android, where it is the most
                     *              used gesture after Home.
                     * "policies" — the left edge opens the first policies app instead, which
                     *              is what it did before; the right edge still goes back.
                     * "none"     — neither edge is claimed, so both fall through to whatever
                     *              is bound under Edge and corner bindings.
                     */
                    property string sideEdges: "back"

                    /**
                     * What swiping up from the bottom edge does.
                     *
                     * "android" — up is Home; up from the home screen opens the app drawer,
                     *             following the finger; up and hold opens Recents.
                     * "drawer"  — the edge only ever opens the drawer, as it did before.
                     *             Keeps the old muscle memory, at the cost of Home and
                     *             Recents having no gesture at all.
                     */
                    property string bottomEdge: "android"
                }

                property JsonObject appDrawer: JsonObject {
                    // "name" | "nameDesc" | "category" | "usage". Only the unsearched grid
                    // is sorted: with a query, relevance is the order, and re-sorting it
                    // would discard the ranking the user is typing towards.
                    property string sortMode: "name"
                    /// How tall the bottom-edge strip that starts a pull-up drag is. Same
                    /// idea as the shade's pull-down edge, and the same default.
                    property int edgeDragHeight: 8
                    property bool showSortButton: true
                    property bool showCategoryFilter: true
                    /// Shows a GNOME-style workspace overview strip with live screencopies
                    /// between the search bar and the app grid.
                    property bool showWorkspacesOverview: false
                    /// Long-press opens an Android-style menu on the tile. Off restores the
                    /// old behaviour, where a long-press dropped the app on the home screen.
                    property bool longPressMenu: true
                    /// Hold an app and drag it out: the drawer steps aside and the app opens
                    /// where it is dropped, with a preview of the layout it will make.
                    property bool dragToLaunch: true
                    /// How long the finger rests at a side edge during that drag before the
                    /// neighbouring workspace comes in, in milliseconds.
                    property int edgeSwitchDelay: 600
                    /// A predicted row above the grid, from the same launch history the
                    /// "Most used" sort reads. Hidden automatically when that sort is on.
                    property bool showSuggestions: true
                    /// The shell's own panels — clipboard, emoji, translator, downloader —
                    /// offered as a row instead of only when their name is typed.
                    property bool showToolShelf: true
                    property bool showClipboardResults: true
                    property bool showFileResults: true
                    /// File matches come from the whole filesystem, not only the Search
                    /// directory: on the tablet the drawer is the only launcher there is.
                    property bool searchWholeSystem: true
                    /// Quick toggles (Wi-Fi, Bluetooth, dark mode…) matching the query, as
                    /// switches beside the results.
                    property bool showQuickToggleResults: true
                    property int sideResultLimit: 6
                    /// 0 derives the tile from the screen, which is what a tablet wants.
                    property int tileWidth: 0
                    property int iconSize: 0
                }
            }
            property JsonObject phone: JsonObject {
                // Active phone integration service: "" (auto/legacy), "iiTools", "kdeconnect", "off"
                property string service: ""
                property bool kdeconnectEnabled: true
                // Shell actions offered to the phone through KDE Connect's Run Command plugin
                // (mirror, recording, media, lock...). Written into kdeconnect's own config.
                property bool remoteCommands: true
                // Keep phone notifications in the desktop list/popups too, not only the Phone tab
                property bool mirrorNotificationsToDesktop: true
                property bool showPeripheralCards: true
                property JsonObject contacts: JsonObject {
                    property bool enabled: true
                    property list<string> favoriteIds: []
                    property bool showAvatars: true
                    property string sortBy: "first" // "first" | "last"
                    // Android exports every raw contact from every sync adapter, so
                    // spam lists and SIM imports show up as bare phone numbers
                    property bool hideUnnamed: true
                }
                property JsonObject scrcpy: JsonObject {
                    property bool stayAwake: false  // bare scrcpy default — don't add overhead
                    property bool turnScreenOff: false  // turning screen off causes input delay on Samsung (touch sampling rate drops)
                    property bool noPowerOn: false  // bare scrcpy default
                    property bool noAudio: false
                    property bool showTouches: false
                    property bool fullscreen: false
                    property bool alwaysOnTop: false
                    property int maxFps: 0  // 0 = use device's native frame rate (matches bare `scrcpy`)
                    // 8M starved a 120 Hz phone screen of bits (about 65 kbit a frame) and the picture
                    // smeared in motion; USB has the room, and the network is capped below.
                    property string bitRate: "20M"
                    property int maxSize: 0
                    property int videoBuffer: 0  // scrcpy 4.0 default is 0ms — 80ms adds visible latency
                    property bool useWireless: false
                    property bool autoWirelessIp: true  // resolve IP live from KDE Connect instead of the manual field
                    // Android 11+ wireless debugging re-rolls its port whenever adbd restarts (a screen
                    // unlock is enough), which kills any running scrcpy. `adb tcpip 5555` pins a classic
                    // TCP port that survives those restarts, until the phone reboots. Off by default:
                    // it reconfigures the phone's debugging daemon, which is the user's call to make.
                    property bool pinAdbPort: false
                    // Off when an external keeper (such as adbkeeper) owns the wireless adb link. Two keepers
                    // fight over it and leave two transports for one phone, and plain `adb` then fails with
                    // "more than one device". Off, the shell only reads `adb devices`.
                    property bool manageAdbConnection: true
                    // adbd comes back a few seconds after each restart, but whatever was
                    // mirroring died with it — reopen the same window once the phone answers.
                    property bool autoResume: true
                    // Caps for a session that runs over the network. Wi-Fi latency is
                    // jitter (power save, roaming scans, two hops through the AP), not
                    // bandwidth: fewer frames and bits mean shorter queues on the air.
                    // Only ever tightens the settings above; USB keeps them as they are.
                    property JsonObject wireless: JsonObject {
                        property bool limit: true
                        property int maxFps: 60
                        property string bitRate: "14M"
                        property int maxSize: 0
                        property string codec: "auto"
                    }
                    property string wirelessIp: ""
                    property string wirelessPort: "5555"
                    property bool showTerminal: false
                    // "uhid" makes the phone see a real hardware keyboard: accents, dead keys and the
                    // PC's layout work, and shortcuts reach apps. "sdk" is scrcpy's old injected-text
                    // mode, for the phones where UHID is refused.
                    property string keyboardMode: "uhid"
                    // Copy on either side, paste on the other, while a mirror is open.
                    property bool clipboardSync: true
                    // Phone screen recordings (scrcpy --record). Empty folder means ~/Videos.
                    property JsonObject recording: JsonObject {
                        property string folder: ""
                        property bool withAudio: true
                        // Its own quality, not the mirror's: a recording has no latency to
                        // protect, and a 60 fps file spends its bits on sharper frames than
                        // the phone's 120 Hz refresh would leave per frame. Over the network
                        // it is held to 16M, and to 6M on a weak link.
                        property string bitRate: "24M"
                        property int maxFps: 60
                    }
                    // The mirror the Phone sidebar draws inside itself.
                    property JsonObject embed: JsonObject {
                        // Off sends the Mirror card back to opening a separate
                        // scrcpy window, which is what it did before the
                        // sidebar could draw the phone itself.
                        property bool enabled: true
                        // The sidebar unloads its content soon after closing, which
                        // took the mirror down with it and made every trip back pay
                        // for a fresh connection. The session outlives the page by
                        // this much; the phone is still encoding during it, so 0
                        // turns the behaviour off entirely.
                        property int keepWarmSeconds: 120
                    }
                    property JsonObject appMode: JsonObject {
                        property bool enabled: true
                        property bool showAppIcons: true // Pull each app's launcher icon off the phone over adb
                        property string iconShape: "oneui" // Launcher-style mask for those icons, keys in AndroidIconMask.shapes
                        property bool flexDisplay: true
                        // What to do with the phone when a session ends: "home" leaves it on its
                        // home screen and unlocked, "continue" moves the app back to the phone's
                        // own screen instead of destroying it, "lock" puts the phone to sleep.
                        property string onSessionEnd: "home"
                        // Wake the phone and dismiss its lockscreen before launching. Only gets
                        // through when the phone already trusts this situation (extended unlock);
                        // a phone that wants its PIN is left alone and gets the unlock mirror.
                        property bool autoUnlock: true
                        property int displayWidth: 1280
                        property int displayHeight: 960
                        property int density: 160
                        property bool keepActive: true
                        property bool systemDecorations: true
                        property list<string> favoritePackages: []
                    }
                }
                property JsonObject webcam: JsonObject {
                    property bool enabled: false
                    property string cameraFacing: "front" // "front" | "back"
                    property string resolution: "1280x720" // "640x480" | "1280x720" | "1920x1080"
                    property int fps: 30
                    property string bitrate: "4M"
                    property bool mirrorHorizontally: false
                    property int rotateDegrees: 0 // 0 | 90 | 180 | 270
                    property string connection: "wifi" // "wifi" | "usb"
                    property string wifiIp: ""
                    property int port: 4747
                }
                property JsonObject microphone: JsonObject {
                    property bool enabled: false
                    property string connection: "wifi"
                    property string wifiIp: ""
                    property int port: 4748
                    property bool noiseSuppression: false
                    property bool echoCancellation: false
                    property bool autoGainControl: false
                    property int micGain: 100
                    property bool setAsDefault: false
                }
            }
            property JsonObject iiTools: JsonObject {
                property bool enable: true
                // The paired phone is the Phone tab's device (over KDE Connect's entry for
                // the same phone): ii tools drives the dock, widgets and toggles.
                property bool primary: true
                // TCP for the link, UDP for discovery (the same number).
                property int port: 47210
                property JsonObject remote: JsonObject {
                    property bool enable: true
                    // Shut down or restart the PC from the phone (the app asks first).
                    property bool power: true
                }
                // The PC's audio from the phone: devices, apps, EasyEffects.
                property JsonObject audio: JsonObject {
                    property bool enable: true
                }
                // The phone's media players on the PC (as MPRIS players: media widgets, keys).
                property JsonObject media: JsonObject {
                    property bool enable: true
                }
                // CPU, GPU, RAM and FPS on the phone, sampled only while its panel is open.
                property JsonObject perf: JsonObject {
                    property bool enable: true
                }
                // Tell the phone this PC's MAC addresses, so the app can wake it (Wake-on-LAN).
                property JsonObject wol: JsonObject {
                    property bool enable: true
                }
                // Reach this PC from the phone away from home, over Tailscale: keeps
                // Tailscale up while the link runs and tells the phone its tailnet address.
                property JsonObject tailscale: JsonObject {
                    property bool enable: false
                }
                // The link over a USB cable, with no network: `adb reverse` of the link's
                // port when the phone is plugged in with USB debugging allowed.
                property JsonObject usb: JsonObject {
                    property bool enable: true
                }
                // Other PCs linked to this one, straight from helper to helper (paired once
                // through the phone): the copied text and images go to them.
                property JsonObject pcLink: JsonObject {
                    property bool enable: true
                    property bool clipboard: true
                }
                // Do Not Disturb both ways: the shell's own (and chosen modes) silence the
                // phone; the phone's turns on the shell's, or a mode.
                property JsonObject dnd: JsonObject {
                    property bool enable: false
                    property bool phoneFollowsShell: true
                    // Modes that also silence the phone while active.
                    property list<string> modes: []
                    property bool shellFollowsPhone: true
                    // What the phone's DND turns on here: "" for the shell's own DND, or a mode id.
                    property string phoneTurnsOn: ""
                }
                // The PC's timers, recording, alarm and progress as Live Updates on the phone.
                property JsonObject pcLive: JsonObject {
                    property bool enable: true
                }
                // Focus and timers: control pomodoro, timers, stopwatch and alarms from the phone.
                property JsonObject focus: JsonObject {
                    property bool enable: true
                }
                // Voice & meeting console: Discord call controls, speaking roster, and active sensors.
                property JsonObject voice: JsonObject {
                    property bool enable: true
                }
                // What plays on the PC as a media player on the phone (lock screen,
                // Quick Settings), controlling the shell's active player.
                property JsonObject pcMedia: JsonObject {
                    property bool enable: true
                }
                // Media handoff: a web page playing here (xesam:url) continues on the phone
                // at the same point, from the phone's card or, on lock, a notification.
                property JsonObject handoff: JsonObject {
                    property bool onLock: true
                }
                // The PC's wallpaper as the phone's home and lock wallpaper, for a phone that
                // turned "Use the PC's wallpaper" on (a 3840 px JPEG, once per image).
                property JsonObject wallSync: JsonObject {
                    property bool enable: true
                }
                // The desktop wallpaper behind the phone's PC card (a 1080 px JPEG, once per image).
                property JsonObject look: JsonObject {
                    property bool enable: true
                }
                // The phone's storage in the file manager (SFTP + sshfs, as KDE Connect).
                property JsonObject files: JsonObject {
                    property bool enable: true
                }
                // Browse the phone's photos and videos in the Phone tab (read-only).
                property JsonObject gallery: JsonObject {
                    property bool enable: true
                }
                // The phone as this PC's touchpad (uinput: the input group) and keyboard.
                property JsonObject touchpad: JsonObject {
                    property bool enable: true
                }
                // A call's audio on this PC: it becomes the phone's Bluetooth headset (HFP)
                // for that call only. Needs the phone paired over Bluetooth.
                // The phone as a drawing pad for live draw, mapped onto the focused screen.
                property JsonObject draw: JsonObject {
                    property bool enable: true
                }
                property JsonObject present: JsonObject {
                    property bool enable: true
                }
                property JsonObject screen: JsonObject {
                    // Resolution, refresh, scale, side and bitrate are the phone's to choose.
                    property bool enable: true
                    // The screen may go over Wi-Fi through the link when no USB is plugged.
                    property bool wireless: true
                    // Keep playing on this PC too (capture default sink's monitor) instead
                    // of moving every stream onto a silent virtual sink.
                    property bool keepPcAudio: true
                }
                // The phone's camera as this PC's webcam over ii link, instead of DroidCam.
                property JsonObject camera: JsonObject {
                    property bool enable: true
                    property bool useDroidcam: false
                    // "auto": a v4l2loopback device when the module is there (every app
                    // sees it), else a PipeWire camera (no kernel module, fewer apps).
                    property string output: "auto" // "auto" | "v4l2" | "pipewire"
                }
                // The phone's microphone as this PC's mic over ii link (PipeWire source
                // `ii-tools-mic`), instead of scrcpy or DroidCam.
                property JsonObject mic: JsonObject {
                    property bool enable: true
                    property bool useDroidcam: false
                }
                property JsonObject callAudio: JsonObject {
                    property bool enable: true
                    // Every call on the PC by itself (ringing or dialled); off, only on request.
                    property bool auto: true
                }
                // The phone's next alarm, contacts with photos, battery and network, from
                // the app instead of ADB and KDE Connect.
                property JsonObject phoneData: JsonObject {
                    property bool enable: true
                }
                // The phone's calendars (Google, Samsung, Outlook…) in the Timetable, beside or
                // instead of khal. `hidden`/`shown` are phone calendar ids the user chose; one
                // never chosen follows the phone's own visibility. `prefer` is the source kept
                // when khal and the phone hold the same event ("khal" | "phone").
                property JsonObject calendar: JsonObject {
                    property bool enable: true
                    property bool write: true
                    property bool dedupe: true
                    property string prefer: "khal"
                    property bool colors: true
                    property bool hideDeclined: true
                    property bool notify: false
                    property list<string> hidden: []
                    property list<string> shown: []
                }
                // Screenshots both ways: the PC's go to the phone's gallery (queued until
                // it connects), the phone's land in Pictures/Screenshots/Phone with the
                // screenshot preview.
                property JsonObject screenshots: JsonObject {
                    property bool enable: true
                    // Every PC screenshot to the phone's gallery; off, the screenshot
                    // preview offers "Save to phone gallery" instead.
                    property bool autoToPhone: true
                }
                // The clipboard both ways, images included: what is copied here reaches
                // the phone while the link is up; the phone sends its own on request.
                property JsonObject clipboard: JsonObject {
                    property bool enable: true
                    // Let the phone browse cliphist entries and pull older copies.
                    property bool history: true
                }
                // "Send to PC" in the phone's share sheet: links to the browser or the AI
                // chat, text to notes, reminders or tasks, files to the shelf or the AI.
                property JsonObject share: JsonObject {
                    property bool enable: true
                }
                // Phone notifications over the link: Phone tab and popups, with icons,
                // images, actions and replies. KDE Connect's copies are then left out.
                property JsonObject notifications: JsonObject {
                    property bool enable: true
                }
                // Verification codes in the phone's notifications (SMS or app) become a popup
                // here with Copy; copied codes stay out of the clipboard history and are
                // cleared after a while.
                property JsonObject otp: JsonObject {
                    property bool enable: true
                    property bool autoCopy: true
                    property int clearAfter: 60 // seconds, 0 keeps it
                }
                // Calls reported by the app: the call card follows the phone and its buttons
                // work without ADB. Off, or app not reporting: the ADB path as before.
                property JsonObject calls: JsonObject {
                    property bool enable: true
                    // Pause playing PC MPRIS players while a call rings or is active, and
                    // resume only those still paused when it ends (both ii link and ADB).
                    property bool pauseMedia: true
                }
                // Images shared from the phone become the wallpaper (desktop, lock or both).
                property JsonObject wallpaper: JsonObject {
                    property bool enable: true
                }
                // The phone as a stream deck: the shell's actions, apps and these commands.
                property JsonObject deck: JsonObject {
                    property bool enable: true
                    // [{ id, name, icon, command }]: run with bash -c when tapped.
                    property list<var> commands: []
                }
                property JsonObject liveUpdates: JsonObject {
                    property bool enable: true
                }
                // The phone's screen time in the usage app (PC / Phone / All) and the bedtime
                // record. Costs nothing until the app shares it (its own toggle and usage access).
                property JsonObject usage: JsonObject {
                    property bool enable: true
                }
                // The phone's health data (Samsung Health, Health Connect) for ii Vitals.
                // Nothing flows until the app's own "Share with the PC" is on as well.
                property JsonObject vitals: JsonObject {
                    property bool enable: false
                }
                // iPhone and iPad web app, over HTTPS on the home network with this PC's own
                // certificate, or through Tailscale Serve.
                property JsonObject web: JsonObject {
                    property bool enable: false
                    // Allow unlocking this PC from the web app by sending the PC's
                    // password over the encrypted connection.
                    property bool unlock: false
                    // "local": https://<name>.local, same network, a certificate to install once.
                    // "tailscale": the PC's tailnet address, from anywhere.
                    property string mode: "local"
                    // What this PC is called there; the app is tied to it once installed.
                    property string name: ""
                    // HTTPS in local mode; plain HTTP on the loopback behind Tailscale.
                    property int port: 47211
                    // The certificate guide (HTTP), up only while pairing in local mode.
                    property int setupPort: 47212
                }
            }
            property JsonObject localsend: JsonObject {
                property bool autoStart: true
                property string downloadPath: Directories.localSendDownloadPath.replace("file://", "")
                property bool showNotifications: true
                property bool preferPopupOverNotification: true
            }
            property JsonObject googleDrive: JsonObject {
                property bool enabled: false
                property string syncInterval: "3d" // "1h", "4h", "1d", "2d", "3d"
                property bool syncOnBoot: true
                property bool syncOnNetworkChange: false
                property int bandwidthLimitKbps: 0
                property bool pauseOnMeteredConnection: true
                property list<string> backupFolders: []
                property list<string> excludePatterns: ["*.tmp", "*.swp", "*.lock", "node_modules/", ".git/", "__pycache__/"]
                // Empty means the per-machine default: <username>_<distro>_backups.
                // GoogleDriveService also treats the old "ii-backup" default as
                // automatic so existing installs migrate without rewriting config.
                property string driveBasePath: ""
                property bool notifyOnComplete: true
                property bool notifyOnError: true
                property int keepVersions: 3
                property bool deleteRemoteOrphans: false
                property bool onlyModifiedSinceLastSync: false
                property string lastSyncTime: ""
                property string lastSyncStatus: ""
                property int lastSyncFileCount: 0
                property real lastSyncSizeMb: 0.0
                // Durable sync events used by the Drive activity charts. Keep
                // this explicitly typed: nested JsonObject arrays must not use
                // `var` in Quickshell's JSON adapter.
                property list<var> syncHistory: []
                property real totalDriveUsageMb: 0.0
                property real driveQuotaMb: 0.0
                property real driveBackupUsageMb: 0.0
            }
            property JsonObject todo: JsonObject {
                // Choices: "local", "ticktick", or "googleTasks".
                property string provider: "local"
                property int refreshIntervalMinutes: 5
                property JsonObject googleTasks: JsonObject {
                    property string taskListId: ""
                    property string taskListTitle: ""
                }
            }
            property JsonObject vpn: JsonObject {
                property bool enabled: false
                property bool autoConnect: false
                property string backend: "networkmanager"
                property string defaultProfile: ""
                property string defaultProvider: "networkmanager"
                property string recentProvider: "networkmanager"
                property string defaultLocation: ""
                property bool protonSecureCore: false // Adds --securecore; defaultLocation becomes the exit country
                property bool disconnectOnDisable: false
                property bool killSwitch: false
                property bool blockLan: false
                property bool enableDiagnostics: true
            }
            property JsonObject tailscale: JsonObject {
                property bool enabled: false
                property bool autoConnect: false
                property bool acceptDns: true
                property bool shieldsUp: false
                property bool ssh: false
                property string exitNode: ""
                property list<string> advertiseRoutes: []
                property bool advertiseExitNode: false
                property bool showPeers: true
                property bool stopDaemonWhenDisabled: false
                property bool enableDiagnostics: true
            }
            property JsonObject dnsOverTls: JsonObject {
                property bool enabled: false // Desired state, re-applied on startup and network changes
                property string preset: "adguard"
                property string serverName: "dns.adguard-dns.com" // TLS certificate name (SNI)
                property string serverAddress: "94.140.14.14"
                property string fallbackAddress: "94.140.15.15"
                property bool strict: true // "yes" when true, "opportunistic" when false
                property bool routeAllQueries: true // Route every domain through this server
                property bool reapplyOnNetworkChange: true
            }
            property JsonObject screenShader: JsonObject {
                // Name of the shader a left click on the quick toggle turns on.
                // Empty means "whatever the picker offers first".
                property string lastUsed: ""
                // Extra directories to scan for .glsl/.frag files, on top of the shell's
                // own assets/shaders and everything hyprshade already looks at.
                property list<string> extraShaderDirs: []
            }
            property JsonObject appStats: JsonObject {
                // Off by default: the user turns usage tracking on in Settings.
                property bool enable: false
                property int sampleIntervalMs: 10000
                property int flushIntervalMs: 60000
                // Days of history kept. Under "previousMonth" this is a floor rather
                // than the window itself: nothing the previous calendar month needs
                // is dropped, so the window slides between 31 and 62 days and this
                // month can always be compared with the one before it. "fixed" keeps
                // exactly this many days.
                property int retentionDays: 31
                property string retentionMode: "previousMonth"
                // "auto" prefers RAPL and falls back to battery drain; "rapl",
                // "battery" and "none" pin the choice.
                property string energySource: "auto"
                // Sample intervals between full /proc sweeps for new GPU clients.
                // Only a backstop; a new window forces one immediately.
                property int gpuFullEvery: 30
                // Per-app TCP data from the kernel's socket counters, no privilege
                // needed. UDP (QUIC) and connections shorter than one sample are not
                // matched to an app and land in the device's unattributed row.
                property bool trackNetwork: true
                // Seconds without input before foreground time stops accruing.
                // 0 turns the idle monitor off, and time keeps running.
                property int idleTimeoutSec: 300
                // Daemons with no window are recorded either way; this only decides
                // whether they are worth showing next to the apps.
                property bool trackHeadless: true
                property bool showHeadless: false
                // Loads the App usage app (named from when it was an overlay).
                property bool overlayEnabled: true

                // Remember the page, period and metric between openings.
                property string defaultGranularity: "day"
                property string defaultMetric: "fg"
                property bool rememberLastView: true
                property string lastGranularity: "day"
                property string lastMetric: "fg"
                // Stable page key; unavailable pages fall back to App usage.
                property string lastView: "apps"
                // Which day a week runs from. Weeks are calendar weeks so that the
                // one before is always the same seven days, whoever asks.
                property bool weekStartsMonday: true
                // Keep the picked app across openings instead of clearing it.
                property bool keepSelection: false
                // Off by default: it needs the period before the one on screen
                // parsed as well, which doubles the files read for a month.
                property bool showComparison: false
                // Apps under this many seconds for the chosen metric are left out of
                // the list. Duration metrics only; energy is never thresholded.
                property int minDurationSec: 0
                // Source filter when iiTools.usage.enable is on: "all" | "pc" | "phone"
                property string sourceFilter: "all"
            }
            property JsonObject screenTime: JsonObject {
                property bool enable: true
                // { id, kind: "app" | "total", name, keys: [window classes], minutes,
                //   days: [7 bools, Sunday first], enabled, strict }
                property list<var> limits: []
                // Focus schedules: apps blocked between two times of day.
                // { id, name, start: "HH:mm", end: "HH:mm", days, keys, allApps,
                //   enabled, strict }
                property list<var> schedules: []
                // Never blocked by the total limit or an all-apps schedule.
                property list<string> alwaysAllowed: []
                property int warnMinutes: 5
                property bool warnLastMinute: true
                property bool notifyOnLimit: true
                // Minutes between reminders once a limit was ignored; 0 turns them off.
                property int overdueReminderMinutes: 15
                // Seconds the block screen waits before closing the app on its own;
                // 0 waits for a choice.
                property int autoCloseSeconds: 0
                // Salted md5 of the PIN. A speed bump, not a vault.
                property string pinHash: ""
                // Ask for the PIN before a limit is edited, removed or paused.
                property bool pinForEdits: false
            }
            property JsonObject modes: JsonObject {
                // Off by default: once on, modes and routines start on their own triggers.
                property bool enable: false
                // Loads the Modes & Routines app (named from when it was an overlay).
                property bool overlayEnabled: true
                // Presets are added once; deleting one afterwards sticks.
                property bool presetsSeeded: false
                // ModeSchema.PRESETS_REVISION this user last received; presets
                // added after it are seeded once (1 = the original set).
                property int presetsRevision: 1
                // "auto" shows the start/end banner in the island or, without
                // a notch, as a top-centre popup; "off" shows nothing.
                property string flash: "auto"
                property bool lockPill: true
                // Last visited page; unknown keys fall back to Modes.
                property string lastTab: "modes"
                property string lastModeId: ""
                property string lastRoutineId: ""
                // Seconds an auto-started mode's triggers must stay false
                // before it ends, so a workspace switch does not flap it.
                property int graceSec: 5
                // Mode definitions, in priority order (first wins among
                // automatic starts). Shape: see services/modes/ModeSchema.js.
                property list<var> modes: []
                property list<var> routines: []
                // Game detection (services/GameDetector.qml). Signals 1–3 are
                // instant; the GPU heuristic needs `gpuThreshold` % for `holdSec`.
                property JsonObject game: JsonObject {
                    property bool useLauncherClasses: true
                    property bool useDesktopCategory: true
                    property bool useGpuHeuristic: true
                    // MangoHud's log as a game signal; keeps its logging armed
                    property bool useMangoHudLog: false
                    property int gpuThreshold: 45
                    property int holdSec: 20
                    property list<string> extraClasses: []
                    // Never a game, whatever else matches: window class
                    // patterns, or a Steam app id ("558990") for Steam-launched
                    // tools that are not games.
                    property list<string> ignoreClasses: []
                }
            }
            property list<var> bluetoothDeviceImages: []
            property JsonObject bluetooth: JsonObject {
                property JsonObject budsLink: JsonObject {
                    // Off by default: the BudsLink companion app is an optional,
                    // niche integration. With this off, the bridge process never
                    // spawns (see BudsLinkService.shouldBridgeRun) and every
                    // surface falls back to the generic BlueZ controls.
                    property bool enabled: false
                    property bool preferBudsLink: true
                    property bool showIntegrationNotices: true
                    property bool showBatteryBreakdown: true
                    property bool showControlsInBarPopup: true
                    property bool showControlsInConnectionPopup: true
                    property bool showEnhancedSettingsCard: true
                }
            }
            property JsonObject dynamicIsland: JsonObject {
                property bool enable: false
                // "notch" hangs from the top edge (the legacy look); "pills" is the
                // floating cluster of up to three islands.
                property string style: "pills"

                property JsonObject monitor: JsonObject {
                    property bool followFocus: true
                    property string name: ""
                }

                property JsonObject behavior: JsonObject {
                    property bool autoHide: false
                    property bool hideOnFullscreen: true
                    // Hover is an intent, not a hit: see IslandHoverIntent.
                    property int sideExpandDwellMs: 160
                    property int dashboardDwellMs: 320
                    // One grace for the island and for its bubbles; see
                    // IslandPolicy.collapseGraceMs. 450 is what the bubbles already
                    // used, and the island now matches them instead of lingering.
                    property int collapseGraceMs: 450
                    // How long state-derived triggers stay muted after a boot, a reload
                    // or an unlock, when the system restores state in bulk.
                    property int quietWindowMs: 1200
                    // Hold to reveal: the dashboard only opens once the pointer has
                    // rested on the island for this long, and the island swells while
                    // it waits so the hold is visible. Off: a hover opens it.
                    property bool holdToReveal: false
                    property int holdToRevealMs: 700
                    // Click to open the dashboard: hovering still opens an activity's
                    // expanded card, but the dashboard only opens on a left click and
                    // stays until a click lands outside it. Overrides hold to reveal.
                    property bool clickToOpenDashboard: false
                    // Keep the dashboard's quick-toggle grid resident. Off: the grid
                    // is built on open and released after the closing fade. On: built
                    // once and kept, so openings are instant at the price of the
                    // tiles' RAM while idle.
                    property bool keepDashboardLoaded: true
                }

                property JsonObject appearance: JsonObject {
                    // The island's base height. Activities that need more ask for it in
                    // IslandRegistry; everything else is this tall.
                    property int height: 42
                    property bool dropShadow: true
                    // "layer" follows the shell's surfaces; "deep" is the darker,
                    // iOS-like ground.
                    property string surface: "layer"
                }

                property JsonObject notch: JsonObject {
                    property bool centerInBar: false
                    property bool clickToExpand: false
                    property bool singleWidgetExpanded: false
                }

                property JsonObject pills: JsonObject {
                    property int height: 38
                    property int gap: 8
                    property int maxIslands: 3
                    // The liquid neck between two islands as one detaches. Falls back to
                    // a plain slide where the shader is unavailable.
                    property bool gooeyMorph: true
                }

                property JsonObject dashboard: JsonObject {
                    property list<string> pages: ["controls", "notifications", "widgets", "wallpapers", "workspaces"]
                    property bool showActivityHero: true
                    property string photoWidgetPath: ""
                    property JsonObject photoWidgetImages: JsonObject {}
                    // The dashboard's grid: the sidebar's quick-toggle system on one page,
                    // sized by its columns and rows. `rows` is a hard limit - edits that
                    // would pack past it are refused.
                    property JsonObject quickToggles: JsonObject {
                        property int columns: 6
                        property int rows: 6
                        property int layoutVersion: 2
                        property list<var> pages: [[
                                { "id": "dashboardToolbar", "type": "dashboardToolbar", "sizeW": 2, "sizeH": 1 },
                                { "id": "network", "type": "network", "sizeW": 2, "sizeH": 1 },
                                { "id": "bluetooth", "type": "bluetooth", "sizeW": 2, "sizeH": 1 },
                                { "id": "volumeSlider", "type": "volumeSlider", "sizeW": 3, "sizeH": 1 },
                                { "id": "brightnessSlider", "type": "brightnessSlider", "sizeW": 3, "sizeH": 1 },
                                { "id": "darkMode", "type": "darkMode", "sizeW": 2, "sizeH": 1 },
                                { "id": "nightLight", "type": "nightLight", "sizeW": 2, "sizeH": 1 },
                                { "id": "idleInhibitor", "type": "idleInhibitor", "sizeW": 2, "sizeH": 1 },
                                { "id": "mediaWidget", "type": "mediaWidget", "sizeW": 4, "sizeH": 2 },
                                { "id": "notifications", "type": "notifications", "sizeW": 1, "sizeH": 1 },
                                { "id": "mic", "type": "mic", "sizeW": 1, "sizeH": 1 },
                                { "id": "screenSnip", "type": "screenSnip", "sizeW": 1, "sizeH": 1 },
                                { "id": "colorPicker", "type": "colorPicker", "sizeW": 1, "sizeH": 1 },
                                { "id": "powerProfile", "type": "powerProfile", "sizeW": 2, "sizeH": 1 },
                                { "id": "audio", "type": "audio", "sizeW": 2, "sizeH": 1 },
                                { "id": "screenRecord", "type": "screenRecord", "sizeW": 2, "sizeH": 1 }
                        ]]
                    }
                }

                // One object per activity in IslandRegistry. `notchHeight` is the
                // contracted height the notch style gives it.
                property JsonObject widgets: JsonObject {
                    property JsonObject clock: JsonObject {
                        property bool enable: true
                        property bool showDate: true
                        property int notchHeight: 36
                    }
                    property JsonObject media: JsonObject {
                        property bool enable: true
                        property string side: "right"
                        property int notchHeight: 52
                    }
                    property JsonObject workspaces: JsonObject {
                        property bool enable: true
                        property string side: "left"
                        property int ttlMs: 2000
                        property bool ignoreSpecial: true
                        property int notchHeight: 36
                    }
                    property JsonObject notification: JsonObject {
                        property bool enable: true
                        property int ttlMs: 4500
                        property int notchHeight: 60
                        // The contracted face as one slim line (title, then the body) instead
                        // of the title over the body.
                        property bool oneLine: false
                    }
                    property JsonObject osd: JsonObject {
                        property bool enable: true
                        property int notchHeight: 72
                    }
                    property JsonObject ai: JsonObject {
                        property bool enable: true
                        property string side: "right"
                        // CPU-based detection cannot see a turn that is purely
                        // "thinking"; hooks report the real state. Off by default.
                        property bool processFallback: false
                        property int notchHeight: 36
                    }
                    property JsonObject clipboard: JsonObject {
                        property bool enable: true
                        property int ttlMs: 2500
                        property int notchHeight: 36
                    }
                    property JsonObject timer: JsonObject {
                        property bool enable: true
                        property string side: "left"
                        property int notchHeight: 36
                    }
                    property JsonObject recording: JsonObject {
                        property bool enable: true
                        property string side: "left"
                        property int notchHeight: 36
                    }
                    property JsonObject dictation: JsonObject {
                        property bool enable: true
                        property string side: "left"
                        property int notchHeight: 44
                    }
                    property JsonObject battery: JsonObject {
                        property bool enable: true
                        property int ttlMs: 5000
                        property int notchHeight: 36
                    }
                    property JsonObject wifi: JsonObject {
                        property bool enable: true
                        property int ttlMs: 3000
                        property int notchHeight: 36
                    }
                    property JsonObject bluetooth: JsonObject {
                        property bool enable: true
                        property int ttlMs: 3000
                        property int notchHeight: 88
                    }
                    property JsonObject keyboard: JsonObject {
                        property bool enable: true
                        property string side: "left"
                        property int notchHeight: 36
                    }
                    property JsonObject localSend: JsonObject {
                        property bool enable: true
                        property bool kdeConnectColumn: true
                        property int notchHeight: 42
                    }
                    property JsonObject progress: JsonObject {
                        property bool enable: true
                        property string side: "left"
                        property int notchHeight: 48
                    }
                    property JsonObject mode: JsonObject {
                        property bool enable: true
                        property int ttlMs: 3000
                        property int notchHeight: 36
                    }
                    property JsonObject update: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject search: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject wallpaper: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject session: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject colorPicker: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject privacy: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject phoneCall: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject fingerprint: JsonObject {
                        property bool enable: true
                    }
                    // Only ever present when a prompt route is opted into (the
                    // `askpass*` switches under bar.floatingNotch); on by itself.
                    property JsonObject askpass: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject alarm: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject windowSwitcher: JsonObject {
                        property bool enable: true
                    }
                    // A Medium/Strong reminder alerting (off: the full-screen alert shows instead).
                    property JsonObject reminder: JsonObject {
                        property bool enable: true
                    }
                    // The next reminder within the hour, beside the clock.
                    property JsonObject reminderSoon: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject songRec: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject sports: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject vpn: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject discordVoice: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject phoneLink: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject phoneMirror: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject earbuds: JsonObject {
                        property bool enable: false
                        property string side: "right"
                        property int notchHeight: 36
                    }
                    // The next calendar event, as a bubble (only while bubbles are on).
                    property JsonObject event: JsonObject {
                        property bool enable: true
                    }
                    // A phone connected over Bluetooth, as a bubble (only while bubbles are on).
                    property JsonObject btPhone: JsonObject {
                        property bool enable: true
                    }
                    property JsonObject weather: JsonObject {
                        property bool enable: false
                        property string side: "right"
                        property int notchHeight: 36
                    }
                    property JsonObject batteryGlance: JsonObject {
                        property bool enable: false
                        property string side: "right"
                        property int notchHeight: 36
                    }
                    property JsonObject date: JsonObject {
                        property bool enable: false
                        property string side: "right"
                        property int notchHeight: 36
                    }
                    property JsonObject systemTray: JsonObject {
                        property bool enable: false
                        property string side: "right"
                    }
                    property JsonObject easyEffects: JsonObject {
                        property bool enable: true
                        property string side: "right"
                    }
                    property JsonObject health: JsonObject {
                        property bool enable: true
                    }
                    // The teleprompter: a user script scrolling through the island.
                    // Every value here is read (and clamped) in one place, by
                    // services/Teleprompter.qml; the faces and the Settings page only
                    // ever talk to the service.
                    property JsonObject teleprompter: JsonObject {
                        property bool enable: false
                        // Lines shown in the contracted face (1..4); the island's
                        // height follows it live.
                        property int lines: 2
                        // Lines shown in the card the hover grows the island into.
                        property int expandedLines: 5
                        // Width of the island's face while prompting.
                        property int width: 520
                        property int fontSize: 22
                        property bool bold: true
                        // Scroll speed, in pixels per second.
                        property int speed: 45
                        // Restart from the top when the script ends.
                        property bool loop: false
                        // 3..2..1 overlay before the scroll starts; 0 disables it.
                        property int countdownSeconds: 3
                        // Flip the text horizontally, for teleprompter glass rigs.
                        property bool mirror: false
                        property bool showProgress: true
                        // Keep the island on screen while prompting: it overrides
                        // auto-hide and the fullscreen hide, because a prompter being
                        // read is the point of the screen.
                        property bool holdVisible: true
                        // The script itself, edited in Settings → Features → Teleprompter.
                        property string text: ""
                        // How long a finished script holds the island before it
                        // gives the surface back; 0 keeps it until stopped by hand.
                        property int finishHoldSeconds: 4
                    }
                }
            }
            property JsonObject dictation: JsonObject {
                property bool enabled: false
                // "fast" (base, 142 MB) or "accurate" (large-v3-turbo, 1.6 GB).
                // A size/latency choice; the language below picks the variant.
                property string quality: "fast"
                // "auto" to let Whisper detect it, a single code ("fr"), or
                // several comma-separated ("en,fr") to detect within that set.
                property string language: "en"
                property bool translateToEnglish: false
                // "paste" (clipboard + Ctrl+V), "type" (synthesised keystrokes),
                // or "clipboard" (copy only). Paste is the default because
                // typing races the receiving app and loses characters in
                // plenty of them; pasting arrives in one piece.
                property string outputMode: "paste"
                property bool pauseMedia: true
                property bool soundFeedback: false
                property int maxDurationSecs: 60
                // CPU threads for transcription. 0 leaves it to the shell,
                // which keeps one core free; Whisper's own default is four
                // regardless of how many the machine has.
                property int threads: 0
                // Primes Whisper with a punctuated sample so it punctuates in
                // kind. Empty picks one to match the language.
                property string punctuationHint: ""
                // Milliseconds between synthesised keystrokes. Voxtype types
                // with no gap by default, which silently loses characters in
                // plenty of apps — the words arrive one letter short.
                property int typeDelayMs: 5
                // Voxtype's own notification carrying the finished text. Worth
                // keeping on: with the text pasted into another window, this is
                // the only place it can be read back if it landed somewhere
                // unexpected.
                property bool notifyOnTranscription: true
                property bool showIndicator: true
                // Keeps the microphone in the bar while idle, as a click target
                // for anyone who would rather not reach for the keybind.
                property bool alwaysShowIndicator: false
                property bool showInIsland: true
            }
            property JsonObject dockToPanel: JsonObject {
                property int iconSize: 25
                property int buttonSpacing: 2
                property bool enableWorkspaceScroll: false
                property bool alignToWorkspace: false
                property bool enableTooltip: false
                property bool enablePreview: false
                property bool enableMacOsMagnification: false
                property real macOsMagnificationScale: 1.6
                property bool isolateMonitors: false
            }
            property JsonObject idle: JsonObject {
                // How long the "Keep awake" inhibitor should survive:
                // "never" (always off at startup), "session" (until logout/reboot), "always"
                property string persistInhibit: "session"
                // Durations offered in the "Keep awake" duration picker, in minutes
                property list<int> quickDurations: [15, 30, 60, 120]
                // Warn before a timed session ends, and let the notification extend it
                property bool notifyOnExpiry: true
                property int warnLeadSec: 60 // 0 disables the warning, keeping only the "ended" notice
                property int extendMinutes: 15 // How much the notification's "Extend" button adds
            }
            property JsonObject userProfile: JsonObject {
                property string imageStyle: "initial" // "initial", "expressive", "custom"
                property string imagePath: Directories.userProfileImagePath
                property string customName: ""
                property string customGreeting: ""
                property string customBio: ""
                property string avatarShape: "Cookie9Sided"
                property string avatarColor: "primary"
            }
            property JsonObject oledSaver: JsonObject {
                property bool enable: false
                property bool antiBurnIn: false // periodically shift widgets to prevent OLED burn-in
                property int cursorHideDelay: 5 // seconds of no mouse movement before the cursor hides again
                property int lockTimeout: 10 // minutes without input on the lock screen before it turns into the Always On Display; 0 = never
                property string clockStyle: "widgets" // "widgets" (the lock's widgets in grey) | "flip" | "dial" | "expressive" | "dots" | "analog" | "info" | "almanac" | "petal" (AodClockFace)
            }
            property JsonObject notes: JsonObject {
                property bool enable: true
                property bool openFloating: true
                /**
                 * The defaults a new note starts from, and the one timing the editor has.
                 *
                 * These live here rather than inside the app's own sheet only because they
                 * are preferences that make sense in a preset. Every one of them replaces
                 * a number that used to be written into the code — a settings page whose
                 * switches configure nothing is worse than no settings page, which is what
                 * the first version of that sheet was.
                 */
                property string defaultPaper: "plain"
                property int paperStrength: 50
                property int autosaveDelay: 400
            }
            property JsonObject emailApp: JsonObject {
                property bool enable: true
                // Default: open floating at the same size as the Cheatsheet.
                property bool openFloating: true
            }
            property JsonObject calendarApp: JsonObject {
                property bool enable: true
                // Default: open floating at the same size as the Cheatsheet.
                property bool openFloating: true
            }
            property JsonObject galleryApp: JsonObject {
                property bool enable: true
                // Default: open as a centered floating window (1240x780).
                property bool openFloating: true
            }
            property JsonObject videoApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
            }
            property JsonObject cameraApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
            }
            property JsonObject musicApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
                property JsonObject downloads: JsonObject {
                    property bool configured: false
                    property string path: FileUtils.trimFileProtocol(`${Directories.home}/Music/ii-music`)
                    property string mediaType: "audio" // "audio" | "video"
                    property string audioFormat: "mp3" // see scripts/ytmusic/download_options.json
                    property int audioBitrate: 320 // 0 (best/auto) | 320 | 192 | 128
                    property int videoResolution: 720 // 480 | 720 | 1080 | 1440 | 2160 | 0 (best)
                    property string organization: "subfolder" // "subfolder" | "flat"
                    property bool writeM3u: false
                    property bool embedMetadata: true
                    property bool embedCoverArt: true
                    property bool embedLyrics: true
                }
            }
            property JsonObject appIcons: JsonObject {
                property string notes: ""
                property string clock: ""
                property string easyEffects: ""
                property string usage: ""
                property string modes: ""
                property string email: ""
                property string calendar: ""
                property string gallery: ""
                property string video: ""
                property string music: ""
                property string filemanager: ""
                property string texteditor: ""
                property string vitals: ""
                property string weather: ""
                property string calculator: ""
                property string programs: ""
                property string monitor: ""
            }
            property JsonObject fileManagerApp: JsonObject {
                property bool enable: true
                // Default: open as a centered floating window (1440x860).
                property bool openFloating: true
            }
            property JsonObject textEditorApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
            }
            property JsonObject easyEffects: JsonObject {
                property bool appEnable: true
                // Which build to run when both are installed: the distro package (false) or
                // the Flatpak. Also read by the Hyprland autostart (hyprland/execs.lua).
                property bool preferFlatpak: false
                property string startTab: "last" // "last" | "presets" | "effects" | "devices"
                // What the quick switchers cycle: "device" keeps to the family of the output
                // device's default preset ("A50 · Music" -> every "A50 · …"), "all" is every preset.
                property string cycleScope: "device"
                property bool osdOnSwitch: true
                // Reapply the output device's default preset when EasyEffects starts (it
                // skips it on Pro Audio sinks: wwmm/easyeffects#5275).
                property bool applyDeviceDefaultOnStart: true
                // Load the new device's default preset whenever the default output or
                // input device changes.
                property bool applyDeviceDefaultOnSwitch: true
                // Knob changes in the editor are heard at once, before "Save to preset".
                property bool liveApply: true
                // The preset hero on the app's Presets page: the same parts as the widget's,
                // each one switchable (Settings > Preset card).
                property JsonObject hero: JsonObject {
                    property bool topography: true
                    property bool topographyReactive: true
                    property int topographyStrength: 100
                    property string art: "shape" // "shape" | "curve" | "none"
                    property bool showDevice: true
                    property bool showState: true
                    property bool showDefault: true
                    property bool showWave: true
                    property bool showCaption: true
                    property bool showName: true
                    property bool showEffects: true
                    property bool showButtons: true
                }
                // The desktop widget (modules/ii/background/widgets/system/EasyEffectsPresetWidget.qml),
                // both its shapes. Each part of the hero can be switched off.
                property JsonObject widget: JsonObject {
                    property string pipeline: "output" // "output" | "input"
                    property bool topography: true
                    // The music (cava) drives the texture; off, it only drifts.
                    property bool topographyReactive: true
                    // Hold the texture still while a program is open on the workspace shown.
                    property bool pauseOnWindows: true
                    // Opacity of the lines, as a percentage of the usual.
                    property int topographyStrength: 100
                    property string art: "shape" // "shape" | "curve" | "none"
                    property bool showDevice: true
                    property bool showState: true
                    property bool showDefault: true
                    property bool showWave: true
                    property bool showCaption: true
                    property bool showName: true
                    property bool showEffects: true
                    property bool showButtons: true
                }
            }
            property JsonObject liveDraw: JsonObject {
                property bool enable: true
                property bool hideInkOnClose: false
                /// How hard a mouse or a finger stroke is steadied, 0–100. The brush trails
                /// the pointer on a short string, so the tremble of a hand on a mouse never
                /// reaches the ink. A pen is never steadied this way: it is precise already.
                property int mouseSmoothing: 60
                /// "workspace": each workspace keeps its own drawing. "screen": one drawing
                /// per monitor that stays put whatever workspace is in front.
                property string sheetMode: "workspace"
                /// The system crosshair instead of the drawn ring under the pointer: the
                /// ring is a frame of a screen-sized surface on every pointer move.
                property bool nativeCursor: false
                /// The board's pattern: "none", "grid", "dots" or "lines".
                property string boardPattern: "grid"
                /// The board's two tones. Literal colours on purpose, like the palette:
                /// a board is paper and chalkboard, and ink chosen against it must not
                /// change colour when the wallpaper does.
                property string boardLight: "#f7f6f2"
                property string boardDark: "#1f2124"
            }
            property JsonObject programsApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
            }
            property JsonObject monitorApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
                property bool history: true
            }
            property JsonObject calculatorApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
            }
            property JsonObject weatherApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
            }
            property JsonObject clockApp: JsonObject {
                property bool enable: true
                property bool openFloating: true
                property string startTab: "last" // "last" | "alarms" | "worldClock" | "timer" | "stopwatch" | "pomodoro" | "bedtime" | "reminders"
                property bool showTimetableEvents: true
                property int timetableLeadMinutes: 15
                property int timetableLookaheadDays: 2
                property bool analogWorldClock: true
                property bool showSecondsInApp: true
                property JsonObject bedtime: JsonObject {
                    property bool enable: false
                    property string time: "23:30"
                    // Nights it applies to, indexed like Date.getDay() of the evening.
                    property list<var> days: [true, true, true, true, true, true, true]
                    property int windDownMinutes: 30
                    // 0 turns the "still up" reminders off.
                    property int remindEveryMinutes: 15
                    // A night ends at this hour of the next morning.
                    property int nightEndsHour: 5
                    // Intrusive mode: past bedtime a full-screen modal takes over; a few
                    // short snoozes, then a countdown and a forced shutdown.
                    property bool intrusive: false
                    property int snoozeMinutes: 5
                    property int maxSnoozes: 3
                    property int shutdownGraceSeconds: 30
                }
                // Mirror the phone's next alarm over ADB or ii link (read-only).
                property JsonObject phoneAlarm: JsonObject {
                    property bool enable: true
                    property int pollMinutes: 10
                    // Only accept alarms owned by known clock/alarm packages. Many Android apps
                    // (Samsung Routines, TickTick, Tasker, reminders, calendars) call
                    // AlarmManager.setAlarmClock() for exact wakeups that are not real alarms.
                    property bool onlyClockApps: true
                    // Packages treated as real alarm clock apps when onlyClockApps is enabled.
                    property list<string> clockPackages: [
                        "com.google.android.deskclock",
                        "com.sec.android.app.clockpackage",
                        "com.android.deskclock",
                        "com.oneplus.deskclock",
                        "com.coloros.alarmclock",
                        "com.miui.clock",
                        "com.huawei.deskclock",
                        "com.hihonor.deskclock",
                        "com.asus.deskclock",
                        "com.lge.clock",
                        "com.htc.android.worldclock",
                        "com.sonyericsson.organizer",
                        "com.motorola.deskclock",
                        "com.android.bbk.clock",
                        "com.vivo.alarmclock",
                        "com.urbandroid.sleep",
                        "droom.sleepIfUCan",
                        "com.amdroidalarmclock.amdroid",
                        "com.alarmclock.xtreme",
                        "com.alarmclock.xtreme.free",
                        "com.simplemobiletools.clock",
                        "org.fossify.clock",
                        "com.better.alarm"
                    ]
                    // Notification app names that mean "the phone's alarm is ringing".
                    property list<string> clockApps: ["Clock", "Relógio", "Alarm", "Alarme", "com.google.android.deskclock", "com.sec.android.app.clockpackage"]
                    // Packages whose alarm-clock alarms aren't alarms (automations/reminders that borrow the API).
                    property list<string> ignorePackages: ["com.samsung.android.app.routines", "com.ticktick.task"]
                }
                // The Reminders tab (Samsung Reminder's model). The list itself lives in
                // $STATE/user/reminders.json; these are its preferences.
                property JsonObject reminders: JsonObject {
                    // "light": a notification · "medium": a full-screen alert and one
                    // chime · "strong": a full-screen alert that keeps ringing.
                    property string defaultAlert: "light"
                    // When an all-day reminder alerts on its day.
                    property string allDayTime: "09:00"
                    property int snoozeMinutes: 5
                    // A ringing "strong" reminder goes quiet after this long.
                    property int autoSilenceMinutes: 1
                    // An alert this late still fires as itself; older ones come in as missed.
                    property int catchUpMinutes: 10
                    property bool wakeFromSuspend: true
                    // The full-screen alert's backdrop: "" = the theme, else #rrggbb.
                    property string alertBackgroundColor: ""
                    property string alertBackgroundImage: ""
                    property bool alertSound: true
                    // Days a completed reminder is kept (0 = forever) and days in the bin.
                    property int autoDeleteCompletedDays: 0
                    property int trashDays: 30
                    // "alertTime" | "modified" | "created" | "name" | "category"
                    property string sortBy: "alertTime"
                    property bool pinImportant: true
                    property bool showCompleted: false
                    // "card" | "list"
                    property string view: "card"
                    property bool categoriesExpanded: true
                    property bool showTemplates: true
                    property string defaultCategory: "default"
                    property bool showInTimetable: true
                    // Two-way sync with Microsoft To Do — the bridge Samsung Reminder itself
                    // offers — through the Outlook sign-in.
                    property JsonObject todoSync: JsonObject {
                        property bool enable: false
                        property int intervalMinutes: 15
                    }
                }
            }
            property JsonObject health: JsonObject {
                property bool enable: true
                property JsonObject alerts: JsonObject {
                    // A strip on the island for a new critical problem.
                    property bool island: true
                    // A notification instead when the island is off.
                    property bool notifyFallback: true
                    // Alerts wait while the focused window is fullscreen (games too) or
                    // Do Not Disturb is on, and arrive as one summary afterwards.
                    property bool holdInFullscreen: true
                    property int maxPer10Min: 3
                }
                property JsonObject sources: JsonObject {
                    property bool units: true
                    property bool userUnits: true
                    property bool appLaunches: true
                    property bool crashes: true
                    property bool journal: true
                    property bool drives: true
                    property bool filesystems: true
                    property bool firmware: true
                    property bool packages: true
                    property bool pressure: true
                    property bool thermals: true
                    property bool timesync: true
                    // Packages built here that a library or Qt update broke.
                    property bool rebuild: true
                    // The shell's own helpers and memory.
                    property bool shell: true
                    // How long each boot took, and which unit slowed it.
                    property bool boot: true
                    // Battery wear, GPU resets, machine checks, OOM kills, fans, buses.
                    property bool hardware: true
                    // QML errors in the shell's log. Off: following the log keeps a
                    // `qs log` process of about 50 MB running.
                    property bool shellLog: false
                }
                property JsonObject noise: JsonObject {
                    // A journal error group is "known" once it appeared on this many of
                    // the last `ofLastBoots` boots; known groups never alert.
                    property int knownAfterBoots: 3
                    property int ofLastBoots: 5
                    // A known group that stayed away this long counts as new again.
                    property int quietDaysForNew: 14
                }
                property JsonObject thresholds: JsonObject {
                    property int diskWarnPercent: 90
                    property int diskCritPercent: 97
                    property int psiMemPercent: 10
                    property int restartLoop: 5
                    // The shell's memory, in MiB, past which it is a finding.
                    property int shellMemoryMb: 1200
                    // Battery health (full charge against design, %) to warn below;
                    // 20 points lower is critical.
                    property int batteryWearPercent: 80
                }
                property JsonObject assistant: JsonObject {
                    // The "Explain with the assistant" button. Nothing is sent until it
                    // is pressed; `policies.ai` = 0 hides it as well.
                    property bool enable: true
                    // User and host names, the home path, IP and MAC addresses are
                    // replaced before anything leaves the computer.
                    property bool redact: true
                }
                property int historyDays: 30
                // scripts/quickshell-guard/qs-guard.sh, which starts the shell: read
                // from config.json at the next start, since the shell is not up yet.
                property JsonObject guard: JsonObject {
                    // Hyprland notifications when the shell cannot start or crashes,
                    // and a restart after a crash. Off: the guard just runs qs.
                    property bool enable: true
                    // A terminal on the rebuild script when a Qt update is why.
                    property bool openTerminal: true
                }
            }
            property JsonObject vitals: JsonObject {
                property bool enable: true
                property bool openFloating: true
                // Where steps come from: "auto" (Samsung, else Health Connect's top app),
                // "health" (Health Connect's top app) or "phone" (the phone's own counter).
                property string stepsFrom: "auto"
                // Days the PC keeps: 0 (forever), 365 or 90.
                property int retentionDays: 0
                property JsonObject bedtime: JsonObject {
                    // Clock's Bedtime draws the watch's nights before its usage estimate.
                    property bool enable: true
                }
                property JsonObject assistant: JsonObject {
                    // Read-only vitals tools for the assistant; their answers leave the PC.
                    property bool enable: false
                }
            }
            property JsonObject windowSwitcher: JsonObject {
                property bool enable: true
                // Windows on every workspace (special ones included), or only those on screen.
                property bool includeOtherWorkspaces: true
                // Only the windows on the monitor Alt+Tab is pressed on.
                property bool currentMonitorOnly: false
                // Live window previews on the island's cover flow and the floating panel.
                property bool showThumbnails: true
                // Holding one selection this long peeks at the window where it is; 0 never peeks.
                property int peekDelayMs: 600
                // The peek shows the window's whole workspace (its other windows, the bar kept),
                // not the window alone over the wallpaper.
                property bool peekWholeWorkspace: false
                // A one-line key reminder under the switcher.
                property bool showKeyHints: true
                // Alt+letter on the desktop opens the switcher already searching. Off: typing
                // searches only once Alt+Tab has opened it.
                property bool searchAnywhere: false
                // Switches immediately on a quick Alt+Tab tap without UI delay.
                property bool snappySwitch: true
            }
            property JsonObject reopenClosedWindow: JsonObject {
                property bool enable: true
                // How many closed windows are remembered. Memory only, never written to disk.
                property int depth: 10
                // A window closed sooner than this after it opened (a splash screen, a prompt) is not remembered.
                property int minLifetimeMs: 1500
                // App classes whose closes are never remembered, matched case-insensitively.
                property list<string> ignoredClasses: ["org.quickshell", "quickshell", "xdg-desktop-portal-gtk", "org.freedesktop.impl.portal.desktop.kde", "org.kde.polkit-kde-authentication-agent-1", "hyprpolkitagent", "hyprland-share-picker", "pinentry-qt", "gcr-prompter"]
            }
            property JsonObject contextMenu: JsonObject {
                // "comfortable" (58 px pill rows) or "compact" (34 px rows, an
                // icon bar on top, the card as narrow as its content).
                property string style: "comfortable"
                // "inline" swaps a submenu into the same card; "cascade" opens it
                // as a second card beside the menu.
                property string submenus: "inline"
                // Size of every menu, 0.5-2 (50-200 %), on top of the style.
                property real scale: 1.0
                // One object per menu the user arranged:
                // { menu, order: [entry ids], bar: [entry ids], hidden: [entry ids] }.
                // A menu without one uses its declared defaults.
                property list<var> layouts: []
                // User entries: { id, menu, symbol, title, command }. The command
                // runs in bash with $II_CONTEXT_TARGET set to what was clicked.
                property list<var> customEntries: []
            }
            property JsonObject lyricsService: JsonObject {
                property bool enable: true
                property bool enableGenius: true
                property bool enableLrclib: true
                property bool enableBetterlyrics: true
                property bool enableYtmusic: true // requires ytmusicapi in venv
                // Free word-synced sources, asked only when BetterLyrics has no word timing.
                property bool enableLrcmux: true
                property bool enableNetease: true
                // "auto" | "betterlyrics" | "lrcmux" | "netease" | "lrclib" | "ytmusic" | "genius"
                // auto = word sync (betterlyrics → lrcmux → netease) → betterlyrics lines → lrclib synced
                //        → lrclib plain → ytmusic → genius
                property string lyricsProvider: "auto"
            }
            property JsonObject update: JsonObject {
                // Whether the Settings "Update" button also overlays the fork's
                // dots/.config/hypr onto ~/.config/hypr (passes --hypr/--no-hypr
                // to setup-ii-p3drovfx.sh). See AboutConfig.qml.
                property bool replaceHyprConfig: true
                // How often ShellUpdates probes the fork's remote for new
                // commits: "disabled" | "10min" | "hourly" | "daily" | "weekly".
                property string autoCheckInterval: "disabled"
                // Epoch ms of the last completed automatic check. Persisted so a
                // daily/weekly period is not restarted from zero on every shell
                // restart. Written by ShellUpdates, not by the settings UI.
                property real lastAutoCheck: 0
                // Ask the AI tab's current model for a plain-language summary of
                // the new commits after a check finds at least aiSummaryMinCommits
                // of them. Off by default: it spends a request on the user's key.
                // A manual "Summarize" button works regardless of this switch.
                property bool aiSummary: false
                property int aiSummaryMinCommits: 10
            }
            property JsonObject mediaDownloader: JsonObject {
                property bool enabled: true
                property string downloadPath: FileUtils.trimFileProtocol(`${Directories.home}/Downloads`)
                property int maxConcurrent: 2
                property string defaultFormat: "best"
                property bool embedMetadata: true
                property bool writeThumbnail: false
                property bool addChapters: true
                property string proxy: ""
                property int rateLimit: 0
                property bool throttleBypass: false
                property bool useAria2c: false
                property string extraArgs: ""
                property bool keepHistory: false
                property string lastUsedFormat: "best"
                property string videoResolution: "best"
                property string videoCodec: "any"
                property int audioBitrate: 0
                property string audioCodec: "any"
                property string lastUsedResolution: "best"
                property bool showAdvancedArgs: false
            }
            property JsonObject soundcore: JsonObject {
                property string macAddress: ""
                property string model: "SoundcoreA3028"
            }
            property JsonObject tiling: JsonObject {
                property bool enable: false
                // "quickTile": float the window and set exact geometry on drop
                // "preview": only draw the overlay, never touch the window
                // "hybrid": quick-tile floating windows, preview-only for
                //           windows currently in the Hyprland layout tree
                property string mode: "quickTile"
                // Off means the overlay only appears for keyboard quick-tile.
                property bool showOnDragStart: true
                // Restore pre-tile geometry and float state when a tiled window
                // is dragged back out of its zone.
                property bool restoreOnUntile: true
                // Super + Alt + arrow moves the focused window zone by zone, and
                // untiles it when it is already against that side of the screen.
                property bool keyboardQuickTile: true
                // Super + drag drops a window into the zone under the cursor.
                // Off leaves the keyboard the only way in, for people who would
                // rather a grabbed window went exactly where they put it.
                // Resizing a tiled window still pulls its neighbours along:
                // that adjusts a layout already there rather than tiling by
                // grab, and follows coResize below.
                property bool dragQuickTile: true

                property JsonObject detection: JsonObject {
                    // Companion Hyprland binds on the drag/resize mouse combos.
                    // The only way a drag is detected: client-side titlebar
                    // drags fire no bind, and inferring them from window motion
                    // was dropped because nothing reports the button coming up.
                    property bool useKeybinds: true
                    // How often the active window is sampled between gestures.
                    // Only used to keep a pre-drag geometry worth restoring to,
                    // so there is nothing to gain by doing it often.
                    property int idleHz: 5
                    property int activeHz: 90
                    // How far the window has to move before a drag counts as
                    // having left the place Hyprland would put it back to.
                    property int trackingTolerancePx: 2
                }

                property JsonObject coResize: JsonObject {
                    property bool enable: true
                    // How near a shared edge a resize has to land to pull its
                    // neighbours along.
                    property int edgeTolerancePx: 8
                    // Tiling one window takes the whole workspace with it:
                    // every other window on it is floated and given a zone, so
                    // they all share edges and one divider drag moves the lot.
                    // Off by default - it hands the workspace over wholesale
                    // and leaves Hyprland's own layout with nothing to tile.
                    property bool adoptWorkspace: false
                    // The reverse: untiling one window hands the whole
                    // workspace back, every window the assistant placed on it
                    // returning to where it was. Closing a window is not
                    // untiling it - what it leaves behind is still the
                    // arrangement that was asked for.
                    property bool releaseWorkspace: false
                }

                property JsonObject overlay: JsonObject {
                    property real zoneOpacity: 0.28
                    property real hoveredOpacity: 0.55
                    property int cornerRadius: 12
                    property bool showLabels: true
                    property int fadeDuration: 150
                    // How long the strip of layout names stays up after the
                    // layout is cycled.
                    property int layoutHintDuration: 1400
                    // How long the zones are shown after a keyboard
                    // quick-tile, which has no drag to show them during. Long
                    // enough to see where the window landed, short enough that
                    // arrowing a window across the screen is not one continuous
                    // flash.
                    property int quickTileDuration: 500
                    // Marks a zone holding more than one window while nothing is
                    // being dragged. Windows stacked in a zone are otherwise
                    // indistinguishable from one window sitting there.
                    property bool stackIndicator: true
                }

                property JsonObject gaps: JsonObject {
                    // Read gaps_in / gaps_out from Hyprland instead of the
                    // values below.
                    property bool followHyprland: true
                    property int outer: 8
                    property int inner: 4
                }

                // Preset id used by any monitor without an entry below.
                property string defaultPreset: "kde"
                // Per-monitor layouts. Each entry looks like:
                //   { name: "DP-1", preset: "custom", gapsOverride: null,
                //     zones: [{ x, y, w, h, label }] }
                // where x/y/w/h are 0..1 fractions of the usable area.
                property list<var> monitors: []
            }
            property JsonObject wallpapers: JsonObject {
                property string service: "wallhaven" // "unsplash" or "wallhaven"
                property string sort: "favourites"
                property bool showAnimeResults: false // only for wallhaven service
                property JsonObject paths: JsonObject {
                    property string download: FileUtils.trimFileProtocol(`${Directories.home}/Pictures/Wallpapers`)
                    property string nsfw: FileUtils.trimFileProtocol(`${Directories.home}/Pictures/Wallpapers/NSFW`)
                }
            }
        }
    }
}
