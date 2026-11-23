// 0.9.14 unit tests for the reminder time parser and the quick / custom times (nav.js PREMIND). Run: node tools/test_remind_time.js
// It reads the PREMIND block out of nav.js (between the PREMIND-BEGIN and PREMIND-END lines) and runs it with a fixed clock.
const fs = require('fs'), path = require('path');
process.env.TZ = process.env.TZ || 'Asia/Kuala_Lumpur';
const src = fs.readFileSync(path.join(__dirname, '..', 'nav.js'), 'utf8');
const a = src.indexOf('// PREMIND-BEGIN'), b = src.indexOf('// PREMIND-END');
if (a < 0 || b < 0) { console.log('FAIL PREMIND block not found in nav.js'); process.exit(1); }
const window = {};
new Function('window', src.slice(a, b))(window);
const P = window.PREMIND;
let pass = 0, fail = 0;
function eq(name, got, want) {
  const g = JSON.stringify(got), w = JSON.stringify(want);
  if (g === w) { pass++; console.log('PASS ' + name); } else { fail++; console.log('FAIL ' + name + '  got ' + g + ' want ' + w); }
}
const NOW = new Date(2026, 10, 20, 14, 1, 30, 0).getTime();     // Fri 20 Nov 2026 14:01:30 local
const MIN = 60e3, H = 3600e3, D = 864e5;
const at = (y, mo, d, h, mi) => new Date(y, mo - 1, d, h, mi, 0, 0).getTime();
// relative
eq('in 1 minute', P.parse('remind me in 1 minute to drink water', NOW) - NOW, MIN);
eq('in a minute', P.parse('in a minute', NOW) - NOW, MIN);
eq('in 5 hours', P.parse('remind me in 5 hours to stretch', NOW) - NOW, 5 * H);
eq('in 30 min', P.parse('remind me in 30 min to eat', NOW) - NOW, 30 * MIN);
eq('in 30m', P.parse('in 30m check the oven', NOW) - NOW, 30 * MIN);
eq('in 3 mins', P.parse('in 3 mins', NOW) - NOW, 3 * MIN);
eq('in 2 hrs', P.parse('in 2 hrs', NOW) - NOW, 2 * H);
eq('in 2h', P.parse('in 2h', NOW) - NOW, 2 * H);
eq('in 1 hr', P.parse('in 1 hr', NOW) - NOW, H);
eq('in an hour', P.parse('remind me in an hour to call', NOW) - NOW, H);
eq('in half an hour', P.parse('remind me in half an hour to call', NOW) - NOW, 30 * MIN);
eq('in an hour and a half', P.parse('in an hour and a half', NOW) - NOW, 90 * MIN);
eq('in 1.5 hours', P.parse('in 1.5 hours', NOW) - NOW, 90 * MIN);
eq('in 2 hours 30 minutes', P.parse('in 2 hours 30 minutes', NOW) - NOW, 150 * MIN);
eq('in 2h30m', P.parse('in 2h30m', NOW) - NOW, 150 * MIN);
eq('in 2 hours and 15 min', P.parse('in 2 hours and 15 min', NOW) - NOW, 135 * MIN);
eq('in ten minutes (word)', P.parse('in ten minutes', NOW) - NOW, 10 * MIN);
eq('in forty-five minutes', P.parse('in forty-five minutes', NOW) - NOW, 45 * MIN);
eq('in 3 days', P.parse('remind me in 3 days to pay rent', NOW) - NOW, 3 * D);
eq('in 2d', P.parse('in 2d', NOW) - NOW, 2 * D);
eq('after 20 minutes', P.parse('after 20 minutes', NOW) - NOW, 20 * MIN);
eq('10 min from now', P.parse('10 min from now', NOW) - NOW, 10 * MIN);
eq('2 hours later', P.parse('2 hours later', NOW) - NOW, 2 * H);
eq('IN 5 MIN (caps)', P.parse('REMIND ME IN 5 MIN', NOW) - NOW, 5 * MIN);
// tomorrow
eq('tomorrow at 8 = 8:00', P.parse('remind me tomorrow at 8 to call mum', NOW), at(2026, 11, 21, 8, 0));
eq('tomorrow at 8pm', P.parse('tomorrow at 8pm', NOW), at(2026, 11, 21, 20, 0));
eq('tomorrow 7:30', P.parse('tomorrow 7:30', NOW), at(2026, 11, 21, 7, 30));
eq('tomorrow 12am = 0:00', P.parse('tomorrow 12am', NOW), at(2026, 11, 21, 0, 0));
eq('at 6 tomorrow', P.parse('call mum at 6 tomorrow', NOW), at(2026, 11, 21, 6, 0));
eq('tomorrow (no time) = 9:00', P.parse('remind me tomorrow to water plants', NOW), at(2026, 11, 21, 9, 0));
eq('tomorrow evening = 20:00', P.parse('tomorrow evening', NOW), at(2026, 11, 21, 20, 0));
eq('tomorrow afternoon = 15:00', P.parse('tomorrow afternoon', NOW), at(2026, 11, 21, 15, 0));
eq('tomorrow at 25 = null', P.parse('tomorrow at 25', NOW), null);
// not this parser's job, or out of limits
eq('in 3 months: null (Talk has its own rule)', P.parse('in 3 months', NOW), null);
eq('3m is not months', P.parse('in 3m', NOW) - NOW, 3 * MIN);
eq('no time: null', P.parse('remind me to buy milk', NOW), null);
eq('in 0 minutes: null', P.parse('in 0 minutes', NOW), null);
eq('in 400 days: null', P.parse('in 400 days', NOW), null);
eq('at 5pm: null (Talk handles clock times)', P.parse('at 5pm', NOW), null);
// strip
eq('strip "in 5 min"', P.strip('remind me in 5 min to stretch'), 'remind me to stretch');
eq('strip "in an hour and a half"', P.strip('call bob in an hour and a half'), 'call bob');
// quick choices
eq('quick 1 min', P.quickAt('1m', NOW) - NOW, MIN);
eq('quick 5 min', P.quickAt('5m', NOW) - NOW, 5 * MIN);
eq('quick 15 min', P.quickAt('15m', NOW) - NOW, 15 * MIN);
eq('quick 1 hour', P.quickAt('1h', NOW) - NOW, H);
eq('quick 5 hours', P.quickAt('5h', NOW) - NOW, 5 * H);
eq('quick Tomorrow 9:00', P.quickAt('tom9', NOW), at(2026, 11, 21, 9, 0));
eq('quick Tomorrow 9:00 just before midnight', P.quickAt('tom9', at(2026, 11, 20, 23, 59)), at(2026, 11, 21, 9, 0));
eq('quick Tomorrow 9:00 at the end of a month', P.quickAt('tom9', at(2026, 11, 30, 10, 0)), at(2026, 12, 1, 9, 0));
eq('quick unknown', P.quickAt('x', NOW), null);
eq('quick labels', P.QUICK.map(q => q.label), ['1 min', '5 min', '15 min', '1 hour', '5 hours', 'Tomorrow 9:00']);
// custom number + unit
eq('custom 7 minutes', P.customAt('7', 'm', NOW) - NOW, 7 * MIN);
eq('custom 2.5 hours', P.customAt('2.5', 'h', NOW) - NOW, 150 * MIN);
eq('custom 1,5 hours (comma)', P.customAt('1,5', 'h', NOW) - NOW, 90 * MIN);
eq('custom 3 days', P.customAt(3, 'd', NOW) - NOW, 3 * D);
eq('custom 0: null', P.customAt('0', 'm', NOW), null);
eq('custom 0.5 min: null (under 1 minute)', P.customAt('0.5', 'm', NOW), null);
eq('custom 366 days: null', P.customAt('366', 'd', NOW), null);
eq('custom text: null', P.customAt('abc', 'h', NOW), null);
eq('custom bad unit: null', P.customAt('5', 'w', NOW), null);
// the list's words
eq('label in 4 min', P.label(NOW + 4 * MIN, NOW), 'in 4 min (14:05)');
eq('label in 1 min', P.label(NOW + MIN, NOW), 'in 1 min (14:02)');
eq('label in 5 h', P.label(NOW + 5 * H, NOW), 'in 5 h (19:01)');
eq('label in 2 h 30 min', P.label(NOW + 150 * MIN, NOW), 'in 2 h 30 min (16:31)');
eq('label tomorrow', P.label(at(2026, 11, 21, 9, 0), NOW), 'Tomorrow 09:00');
eq('label later', P.label(at(2026, 11, 24, 9, 0), NOW), 'Tue 24 Nov 09:00');
eq('untilText 3 days', P.untilText(NOW + 3 * D, NOW), 'in 3 days');
console.log('\n' + pass + ' passed, ' + fail + ' failed');
process.exit(fail ? 1 : 0);
