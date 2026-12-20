-- self == L
-- rawset(t, key, value)
-- Sets the value associated with a key in a table without invoking any metamethods
-- t - A table (table)
-- key - A key in the table (cannot be nil) (value)
-- value - New value to set for the key (value)
select(2, ...).L = setmetatable({
	["GET_STARTED"] = [[
		<h1>Get Started</h1>
		<p>|cFFFF3030Assign admin:|r In order to use GRA, your guild must have a GRA admin.</p>
		<p>Add a newline for example: |cFF00CCFF#GRA:Admin|r or |cFF00CCFF#GRA:Admin1,Admin2,...|r to guild information (no spaces). Require a UI reload.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\getting_started_1.tga" height="128" align="center"/>
		<p></p>
		<p>|cFFFF3030Import members:|r |cFF00CCFFConfig > Import|r to select your raid members.</p>
		<p></p>
		<p>|cFFFF3030Set raid days:|r |cFF00CCFFConfig > Attendance Sheet|r, select raid days to show in the attendance sheet.</p>
		<p></p>
		<p>|cFFFF3030Set raid start time:|r |cFF00CCFFConfig > Attendance Sheet|r, set |cFF00CCFFRaid Start Time|r for your raid. This time is used to check whether members are late or not. You can also set different times for each day.</p>
		<p></p>
		<p>After all above, you can get into raid instance. Start tracking raids by accepting |cFF00CCFFTrack This Raid|r dialog. And don't forget to send roster data to your raid members, or their GRA will show nothing.</p>
	]],
	["EPGP_OPTIONS"] = [[
		<h1>EPGP Options</h1>
		<p>Visit <a href="link">https://wow.gamepedia.com/EPGP</a> for further details about EPGP system.</p>
		<p></p>
		<p>|cFFFF3030All EPGP data are stored in officer notes.|r Your guild leader should revoke the privilege to edit officer note from most of guild members.</p>
		<p></p>
		<p>|cFFFF3030Decay:|r After this, all EP an GP will be converted to integer.</p>
		<p>|cFFFF3030Reset EPGP:|r Set all members' EP and GP to 0.</p>
		<p>This will NOT reset your addon data (roster, logs...). And this will have NO effect on the members who are not in the roster.</p>
	]],
	["START_TRACKING"] = [[
		<h1>Start Tracking</h1>
		<p>Get into raid instance, accept |cFF00CCFFTrack This Raid|r dialog, done!</p>
		<p>You can manually start or stop tracking by clicking |cFF00CCFFTRACK|r button at the top left corner.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\start_tracking_1.tga" height="32" align="center"/>
		<br/>
		<p>|cFFFF3030Join Time:|r automatically recorded, but can be edited at any time. You should manually set it for the members imported after you have started tracking.</p>
		<p><a href="EDIT_ATTENDANCE">Check here for more information.|r</a></p>
	]],
	["ROSTER"] = [[
		<h1>Import</h1>
		<p>|cFF00CCFFConfig > Import|r, select members then |cFF00CCFFImport|r.</p>
		<br/>
		<h1>Rename</h1>
		<p>|cFF00CCFFConfig > Modify|r, double-click on the member, input new name (fullname, include realm name). Don't forget to |cFF00CCFFSave All Changes|r.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\roster_1.tga" height="64" align="center"/>
		<br/>
		<h1>Delete</h1>
		<p>|cFF00CCFFConfig > Modify|r, simply click the "×" button. Don't forget to |cFF00CCFFSave All Changes|r.</p>
		<br/>
		<h1>Send Roster Data</h1>
		<p>|cFF00CCFFConfig > Send Roster|r, you should always send the newest roster data to your raid members, otherwise they can't find newly added members in their roster.</p> 
	]],
	["RAID_LOGS"] = [[
		<h1>Create</h1>
		<p>|cFF00CCFFRaid Logs > New Raid Log|r, select date then |cFF00CCFFCreate|r.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\raid_log_1.tga" height="64" align="center"/>
		<br/>
		<h1>Delete</h1>
		<p>Select multiple logs with the Ctrl and Shift keys, then |cFF00CCFFDelete Raid Log|r.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\raid_log_2.tga" height="128" align="center"/>
		<br/>
		<h1>Send</h1>
		<p>Select multiple logs with the Ctrl and Shift keys, then |cFF00CCFFSend To Raid|r.</p>
		<p>Only the members in your raid/party can receive your data.</p>
	]],
	["EDIT_ATTENDANCE"] = [[
		<h1>Edit Attendance</h1>
		<p>|cFF00CCFFRaid Logs > select a raid date > Attendance Editor|r</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\edit_attendance_1.tga" height="256" align="center"/>
		<p></p>
		<p>|cFF00CCFFDouble-click on the second column|r, select attendance status.</p>
		<p>|cFF00CCFFClick on the third column|r, set join time (Present) or note (Absent).</p>
		<p>You can also set Raid Start Time for this day.</p>
	]],
	["RAID_LOG_ENTRIES"] = [[
		<h1>Create A New Raid Log Entry</h1>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\raid_log_entries_1.tga" height="64" align="center"/>
		<p>|cFFFF3030EPGP:|r |cFF00CCFFEP Award|r, |cFF00CCFFGP Credit|r, |cFF00CCFFPenalize|r.</p>
		<p>|cFF00CCFFGP Credit:|r Value editbox has a built-in simple arithmetic expression evaluator. I recommend that you use integer instead of decimal.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\raid_log_entries_2.tga" height="64" align="center"/>
		<p>|cFF00CCFFPenalize:|r -EP or +GP, can be changed at any time.</p>
		<p></p>
		<p>|cFFFF3030Loot Council:|r |cFF00CCFFRecord Loot|r</p>
		<br/>
		<h1>Create A New Raid Log Entry Using Float Buttons</h1>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\raid_log_entries_3.tga" height="64" align="center"/>
		<p>|cFF00CCFFLeft-click|r to create a new raid log entry.</p>
		<p>|cFF00CCFFRight-click|r to hide.</p>
		<br/>
		<h1>Edit/Delete A Raid Log Entry</h1>
		<p>|cFFFF3030Edit:|r just click on it!</p>
		<p>|cFFFF3030Delete:|r just click on "×"!</p>
	]],
	["LOOT_DISTRIBUTION_TOOL"] = [[
		<h1>Config</h1>
		<p>|cFFFF3030You still need to distribute loot through loot window.</p>
		<p>|cFF00CCFFConfig > Loot Distr|r</p>
		<p>|cFFFF3030Set quick note buttons (up to 5)|r, these buttons will show when you click |cFF00CCFFNote|r.</p>
		<p>|cFFFF3030Set reply buttons (up to 7, loot master only)|r, |cFF00CCFFNote|r and |cFF00CCFFPass|r buttons are added to the right of the loot frame automatically.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\loot_distr_1.tga" height="256" align="center"/>
		<h1>Loot Frame</h1>
		<p>|cFF00CCFFS:|r socket.</p>
		<p>|cFFFF3030Red ilvl background:|r Warforged or Titanforged.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\loot_distr_2.tga" height="128" align="center"/>
		<br/>
		<h1>Distribution Frame</h1>
		<p>This frame will show automatically if you're loot master.</p>
		<p>Actually, anyone can access this frame through this command: |cFF00CCFF/gra loot|r.</p>
		<img src="Interface\AddOns\GuildRaidAttendance\Media\Help\loot_distr_3.tga" height="256" align="center"/>
	]],
	["ARSeason"] = "AR Season",
	["1.1.0"] = [[
		<h2>|A:UI-HUD-Calendar-1-Mouseover:16:16|a  |cffFFD100Attendance sheet|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  The sheet scrolls sideways instead of starting at a fixed date. It opens at the current week and reaches back to your oldest raid log.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Scroll with |cFF00CCFFShift + mouse wheel|r on the rows, the mouse wheel on the dates, or the green bar under the sheet.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  A month band above the dates shows month and year; a gold line marks where a new month starts. Today is green.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  |cFF00CCFFThis week|r, or a right-click on the date box, goes back to the current week. The date box jumps to the day you pick.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Days with a raid log that are not raid days get a column too.</p>
		<br/>
		<h2>|A:loottoast-arrow-green:16:16|a  |cffFFD100Sending data|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Shares use a new compression library. |cffFF3030Everyone needs this version:|r members on 1.0.1 or older see an update notice instead of the data.</p>
		<br/>
		<h2>|A:QuestNormal:16:16|a  |cffFFD100Good to know|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Progress bars use Blizzard's built-in smooth bar.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Smaller download: libraries come from their upstream projects and dev files are no longer included.</p>
	]],
	["1.0.0"] = [[
		<h1>What's new since the original r97</h1>
		<p>|cffaaaaaaRetail fix-up for Midnight (12.x). Attendance only: EPGP, DKP and loot tools are removed. MIT-licensed with the original author's permission (Help > Credits).|r</p>
		<br/>
		<h2>|A:questlog-questtypeicon-raid:16:16|a  |cffFFD100Tracking|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Members already in the raid count from the raid start.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  New in Config: |cFF00CCFFlate grace|r (minutes).</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Members from other realms are tracked correctly.</p>
		<br/>
		<h2>|A:UI-HUD-Calendar-1-Mouseover:16:16|a  |cffFFD100Attendance sheet|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Starts at the season start, or as far back as it fits. Right-click the |cFF00CCFFstart date|r to reset it.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  New |cFF00CCFFSeason|r attendance rate column.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Double-click a cell to open that raid log at the member, or to create a missing log.</p>
		<br/>
		<h2>|A:common-icon-checkmark:16:16|a  |cffFFD100Attendance editor|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Shows |cffFFD100Late|r and |cffFFD100Left early|r.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Unsaved changes stay with their day.</p>
		<br/>
		<h2>|A:socialqueuing-icon-group:16:16|a  |cffFFD100Roster|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Import only adds members.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Rename keeps alts and history.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  |cffFF8000!|r marks members who left the guild. Right-click them to rename them or mark them as left.</p>
		<br/>
		<h2>|A:Professions-Crafting-Orders-Icon:16:16|a  |cffFFD100CSV|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  |cFF00CCFFImport CSV|r back-fills attendance from a spreadsheet.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Export includes notes.</p>
		<br/>
		<h2>|A:loottoast-arrow-green:16:16|a  |cffFFD100Sending data|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Pick what to send. The receiver sees what it replaces and chooses what to accept.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Only accepted from the |cFF00CCFF#GRA:|r admins, and sent after a boss fight.</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  |cffFF3030Everyone needs this version.|r</p>
		<br/>
		<h2>|A:QuestNormal:16:16|a  |cffFFD100Good to know|r</h2>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  Dates show as day.month.year (month/day on US clients).</p>
		<p>|TInterface\Buttons\WHITE8x8:6:6:0:-3:8:8:0:8:0:8:128:255:0|t  The Invite button is removed.</p>
	]],
	["r97-retail.2"] = [[
		<h1>Retail fix-up, update 2</h1>
		<p>|cFF00CCFF/gra testadmin|r turns admin rights on for this character, for testing without a #GRA: line in the guild info.</p>
		<p>Date columns in Config are saved as soon as you tick a day.</p>
		<p>New |cFF00CCFFSeason|r attendance rate column (sheet and CSV export). Start dates: Config > Seasons.</p>
		<p>Tooltips for Minimal Mode, Date Columns and Attendance Rate Columns. Help > Credits says plainly that GRA is no longer maintained.</p>
	]],
	["r97-retail.1"] = [[
		<h1>Retail fix-up</h1>
		<p>This is GuildRaidAttendance r97 by enderneko (KevinSK), patched to run on retail (Midnight 12.1.7).</p>
		<p>Removed: EPGP, DKP, loot recording and the loot distribution tool. Kept: raid tracking, attendance sheet, raid logs, attendance editor (notes per member), archive, roster import/edit and CSV export.</p>
		<p>CSV export has a new |cFF00CCFFNotes|r column with each member's attendance notes (reasons, late or early leave).</p>
	]],
	["SLASH_COMMANDS"] = [[
		<h1>Slash Commands</h1>
		<p>|cFF00CCFF/gra|r: show GRA main frame.</p>
		<p>|cFF00CCFF/gra anchor|r: show/hide GRA popups anchor.</p>
		<p>|cFF00CCFF/gra exportlocale|r: view localized strings.</p>
		<p>|cFF00CCFF/gra minimap|r: show/hide GRA minimap icon.</p>
		<p>|cFF00CCFF/gra resetposition|r: reset the position of GRA main frame to center.</p>
		<p>|cFF00CCFF/gra resetscale|r: reset the scale and size of GRA windows to their defaults.</p>
	]],
	["r82-release"] = [[
		<h1>Finally, GRA comes out just before Uldir!</h1>
		<p>Old LEGION raid logs are not supported. You have to reset GRA.</p>
		<p>(Config > Profile > Reset Current Profile)</p>
		<p>(Or simply search and delete GuildRaidAttendance.lua in your WTF folder.)</p>
		<br/>
		<h1>About This Version</h1>
		<p>Help is outdated and still WIP.</p>
		<p>EPGP, DKP and Loot Distribution Tool are disabled.</p>
		<p>Raid Logs now has three tabs: summary, attendances(admin) and loots.</p>
		<p>Currently, you can not edit or manually add boss details.</p>
		<p>(PENDING) The new PLoot Helper will be just like the former Loot Distribution tool.</p>
		<br/>
		<h1>You can submit a ticket on GitHub or send me an email to do a Feature Request / Bug Report.</h1>
		<h1>Thank you :)</h1>
	]],
	["r89-release"] = [[
		<h1>Player Attendance Frame</h1>
		<p>Double-click on a player name in Attendance and check it out!</p> <br/>
		<h1>Export CSV</h1>
		<p>This button can be found in Config and Raid Logs.</p> <br/>
		<h1>New AR Calculation Method</h1>
		<p>Method A: AR = PRESENT / (PRESENT + ABSENT)</p>
		<p>Method B: AR = PRESENT / ALL RAID DAYS</p>
		<p>This option can be found in Config.</p> <br/>
		<h1>You can submit a ticket on GitHub to do a Feature Request / Bug Report.</h1>
		<h1>Thank you :)</h1>
	]],
	["r91-release"] = [[
		<h1>Raid Hours</h1>
		<p>Changing raid hours in config will only affect new logs.</p>
		<p>Raid hours of all old logs (except those you've edited) have been updated to your current settings.</p>
		<br/>
		<h1>Raid Logs</h1>
		<p>Now you can add a note to the raid log.</p>
		<p>To perform a mass raid logs editing (raid hours and notes), select several logs then click "Edit" button.</p>
		<br/>
		<h1>Attendance Editor</h1>
		<p>Due to a lot of code changes, there may be some unanticipated errors. Please report on GitHub if you meet it.</p>
	]],
}, {
	__index = function(self, Key)
		if (Key ~= nil) then
			rawset(self, Key, Key)
			return Key
		end
	end
})