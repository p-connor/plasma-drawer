import QtQml

QtObject {
    enum Preset {
        Default,
        ApplicationsOnly,
        All,
        Custom
    }

    required property int preset
    required property var customRunners
    readonly property var defaults: plasmoid.configuration.searchRunnersDefault

    // Before presets, searchRunners was the only setting. Preserve existing priorities.
    readonly property int selected: {
        if (preset >= SearchPresets.Default && preset <= SearchPresets.Custom) {
            return preset;
        }
        return customRunners.length === defaults.length && defaults.every((id, i) => customRunners[i] === id)
            ? SearchPresets.Default : SearchPresets.Custom;
    }

    readonly property var runners: {
        switch (selected) {
        case SearchPresets.Default:
            return defaults;
        case SearchPresets.ApplicationsOnly:
            return ["krunner_services"];
        case SearchPresets.All:
            return allRunners;
        default:
            return customRunners;
        }
    }

    // Keep the default priority first, then include other known and user-added IDs.
    readonly property var allRunners: [...new Set([...defaults, ...plugins.map(plugin => plugin.id), ...customRunners])]

    // TODO: Find some way to load installed plugins dynamically instead of hard-coding the defaults
    readonly property var plugins: [
        {
            id: "baloosearch",
            name: i18nc("KRunner Plugin", "File Search")
        },
        {
            id: "browserhistory",
            name: i18nc("KRunner Plugin", "Browser History")
        },
        {
            id: "browsertabs",
            name: i18nc("KRunner Plugin", "Browser Tabs")
        },
        {
            id: "calculator",
            name: i18nc("KRunner Plugin", "Calculator")
        },
        {
            id: "helprunner",
            name: i18nc("KRunner Plugin", "Help Runner")
        },
        {
            id: "krunner_appstream",
            name: i18nc("KRunner Plugin", "Software Center")
        },
        {
            id: "krunner_bookmarksrunner",
            name: i18nc("KRunner Plugin", "Bookmarks")
        },
        {
            id: "krunner_charrunner",
            name: i18nc("KRunner Plugin", "Special Characters")
        },
        {
            id: "krunner_dictionary",
            name: i18nc("KRunner Plugin", "Dictionary")
        },
        {
            id: "krunner_katesessions",
            name: i18nc("KRunner Plugin", "Kate Sessions")
        },
        {
            id: "krunner_kill",
            name: i18nc("KRunner Plugin", "Terminate Applications")
        },
        {
            id: "krunner_konsoleprofiles",
            name: i18nc("KRunner Plugin", "Konsole Profiles")
        },
        {
            id: "krunner_kwin",
            name: i18nc("KRunner Plugin", "KWin")
        },
        {
            id: "krunner_placesrunner",
            name: i18nc("KRunner Plugin", "Places")
        },
        {
            id: "krunner_plasma-desktop",
            name: i18nc("KRunner Plugin", "Plasma Desktop Shell")
        },
        {
            id: "krunner_powerdevil",
            name: i18nc("KRunner Plugin", "Power")
        },
        {
            id: "krunner_recentdocuments",
            name: i18nc("KRunner Plugin", "Recent Files")
        },
        {
            id: "krunner_services",
            name: i18nc("KRunner Plugin", "Applications")
        },
        {
            id: "krunner_sessions",
            name: i18nc("KRunner Plugin", "Desktop Sessions")
        },
        {
            id: "krunner_shell",
            name: i18nc("KRunner Plugin", "Command Line")
        },
        {
            id: "krunner_spellcheck",
            name: i18nc("KRunner Plugin", "Spell Checker")
        },
        {
            id: "krunner_systemsettings",
            name: i18nc("KRunner Plugin", "System Settings")
        },
        {
            id: "krunner_webshortcuts",
            name: i18nc("KRunner Plugin", "Web Search Keywords")
        },
        {
            id: "locations",
            name: i18nc("KRunner Plugin", "Locations")
        },
        {
            id: "org.kde.activities2",
            name: i18nc("KRunner Plugin", "Activities")
        },
        {
            id: "org.kde.datetime",
            name: i18nc("KRunner Plugin", "Date and Time")
        },
        {
            id: "unitconverter",
            name: i18nc("KRunner Plugin", "Unit Converter")
        },
        {
            id: "windows",
            name: i18nc("KRunner Plugin", "Windows")
        }
    ].sort((a, b) => a.name.localeCompare(b.name))
}
