-- RM Ped Scale | English | Author: https://redmorrow.com/
-- Copy this file to add a language, then set Settings.Language

RMScale = RMScale or {}
RMScale.Phrases = RMScale.Phrases or {}

RMScale.Phrases.en = {
    ui = {
        title       = "The Tailor's Measure",
        subtitle    = 'Stature fitting',
        stature     = 'Stature',
        multiplier  = '×%s',
        natural     = 'As born',
        taller      = '%s%% taller',
        shorter     = '%s%% shorter',
        metric      = 'cm',
        imperial    = 'ft · in',
        presets     = 'Common fittings',
        fine        = 'Fine adjust',
        save        = 'Take the measure',
        saving      = 'Writing it down…',
        revert      = 'Revert',
        leave       = 'Leave',
        fee         = "Tailor's fee",
        free        = 'No charge',
        feeOnSave   = 'charged when a new stature is saved',
        staff       = 'Staff fitting · wide range',
        range       = 'Range %s – %s',
        hintTurn    = 'Drag to turn',
        hintZoom    = 'Scroll to step closer',
        hintLeave   = 'Esc to leave',
        unchanged   = 'This is already your stature.',
        presetHint  = 'Try this fitting on. Fine-tune it with ◄ ► before you save.',
        saveHint    = 'Writes this stature down for your character.',
        keyChoose   = 'choose',
        keyAdjust   = 'adjust',
        keySelect   = 'select',
        keyLeave    = 'leave',
    },

    presets = {
        slight   = 'Slight',
        modest   = 'Modest',
        natural  = 'As born',
        rangy    = 'Rangy',
        lanky    = 'Lanky',
        towering = 'Towering',
    },

    posts = {
        group  = "Tailor's Measure",
        prompt = 'Get measured',
        blip   = "Tailor's Measure",
    },

    notify = {
        saved          = 'The tailor writes it down: %s.',
        charged        = 'Paid $%s for the fitting.',
        unchanged      = 'Nothing changed - no charge.',
        denied         = "The tailor won't measure you.",
        cooldown       = 'Come back in %s seconds for another fitting.',
        funds          = 'You need $%s for the fitting.',
        no_character   = 'Pick a character first.',
        not_now        = "You can't be measured right now.",
        post_only      = 'Visit a tailor to be measured.',
        restored       = 'Your stature was set back to as born.',
        staff_set      = 'Set %s to %s.',
        staff_reset    = 'Reset %s to as born.',
        staff_set_you  = 'Staff set your stature to %s.',
        bad_target     = 'No player with that id.',
        usage_set      = 'Usage: /%s <server id> <multiplier or cm>',
        usage_reset    = 'Usage: /%s <server id>',
        post_printed   = 'Post entry printed to the F8 console.',
        no_permission  = "You don't have permission for that.",
    },
}
