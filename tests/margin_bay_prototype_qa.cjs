const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const { resolve } = require('node:path');
const vm = require('node:vm');

const repo = resolve(__dirname, '..');
const ref = process.argv[2] ?? 'origin/design/forex-newsroom';
const path = 'Prototype/MarginBay-CaiNapHop.html';
const html = execFileSync('git', ['show', `${ref}:${path}`], { cwd: repo, encoding: 'utf8' });
const script = html.match(/<script>([\s\S]*?)<\/script>/)?.[1];
assert.ok(script, `No script found in ${ref}:${path}`);

function openGame(storage = new Map()) {
  const element = () => ({
    children: [],
    append(child) { this.children.push(child); },
    replaceChildren(...children) { this.children = children; },
  });
  const nodes = new Map();
  const document = {
    createElement: element,
    getElementById(id) {
      if (!nodes.has(id)) nodes.set(id, element());
      return nodes.get(id);
    },
  };
  const localStorage = {
    getItem: key => storage.get(key) ?? null,
    setItem: (key, value) => storage.set(key, value),
  };
  const context = vm.createContext({ document, localStorage });
  vm.runInContext(script, context, { filename: path });

  const matchingButtons = prefix => ['actions', 'travel']
    .flatMap(id => document.getElementById(id).children)
    .filter(button => button.textContent.startsWith(prefix));

  return {
    storage,
    state: () => JSON.parse([...storage.values()][0]),
    has: prefix => matchingButtons(prefix).length > 0,
    click(prefix) {
      const buttons = matchingButtons(prefix);
      assert.equal(buttons.length, 1, `Expected one available button beginning with “${prefix}”`);
      buttons[0].onclick();
    },
  };
}

function washOrCarry(game) {
  const hasSmallPlate = game.state().rack.includes(1);
  if (!game.has('Tráng và xếp đĩa') || (hasSmallPlate && game.has('Tráng và xếp đĩa lớn'))) {
    game.click('Bưng khay ra bàn');
  } else {
    game.click('Tráng và xếp đĩa');
  }
}

const cases = [
  ['PT-01', 'Paid rent with $0 left, monitor kept, no trading profit used', () => {
    const game = openGame();
    game.click('Đi Bếp Rita');
    game.click('Nhận ca tám đĩa');
    while (game.state().washed < 8) washOrCarry(game);
    game.click('Bưng khay ra bàn');
    game.click('Ký phiếu nhận công');
    assert.equal(game.state().cash, 3400);
    game.click('Nhận mang cơm tới Nora');
    game.click('Đi Sảnh nhà');
    game.click('Đưa Nora hộp cơm');
    game.click('Đi Bếp Rita');
    game.click('Đưa Rita chiếc hộp rỗng');
    assert.equal(game.state().box, 'empty');
    game.click('Đi Sảnh nhà');
    game.click('Nhặt nắp xanh');
    game.click('Đi Bếp Rita');
    game.click('Trả Rita cả hộp và nắp');
    game.click('Đi Phòng trọ');
    game.click('Hâm một phần cơm');
    game.click('Ngủ đến 08:00');
    game.click('Đi Bếp Rita');
    game.click('Phụ bưng khay buổi sáng');
    assert.equal(game.state().cash, 4000);
    assert.equal(game.has('Phụ bưng khay buổi sáng'), false);
    game.click('Đi Sảnh nhà');
    game.click('Trả $40 tiền thuê');
    assert.equal(game.has('Trả $40 tiền thuê'), false);
    game.click('Khép sổ buổi sáng');
    assert.deepEqual([game.state().cash, game.state().rent, game.state().monitor], [0, 'paid', 'desk']);
  }],
  ['PT-02', 'Two plates pay $3; the same shift cannot be claimed again', () => {
    const game = openGame();
    game.click('Đi Bếp Rita');
    game.click('Nhận ca tám đĩa');
    game.click('Tráng và xếp đĩa lớn');
    game.click('Tráng và xếp đĩa nhỏ');
    game.click('Trả tạp dề');
    assert.deepEqual([game.state().cash, game.state().shift], [2100, 'done']);
    assert.equal(game.has('Nhận ca tám đĩa'), false);
    assert.equal(game.has('Ký phiếu nhận công'), false);
  }],
  ['PT-03', 'Reload after headline; stop fills at 1.0793, broker $13.87, wallet $18', () => {
    let game = openGame();
    game.click('Đặt stop cách giá thoát');
    assert.equal(game.state().stop, 10795);
    game.click('Đi Bếp Rita');
    game.click('Nhận ca tám đĩa');
    while (game.state().t < 990) washOrCarry(game);
    assert.equal(game.state().open, true);
    game = openGame(game.storage);
    while (game.state().t < 1020) washOrCarry(game);
    assert.deepEqual([game.state().cash, game.state().bank, game.state().open], [1800, 1387, false]);
    const afterReload = openGame(game.storage).state();
    assert.equal(afterReload.log.filter(line => line.includes('Rumb đề nghị')).length, 1);
    assert.equal(afterReload.log.filter(line => line.includes('quầy bán nước')).length, 1);
    assert.equal(afterReload.log.filter(line => line.includes('Stop khớp ở 1.0793')).length, 1);
    assert.equal(afterReload.bank, 1387);
  }],
  ['PT-04', 'One pawn payout of $19.80; withdrawal and rent debit are separate', () => {
    const game = openGame();
    game.click('Tháo màn phụ đem hỏi giá');
    game.click('Đi Quầy Barry');
    assert.equal(game.state().cash, 1800);
    game.click('Bán màn · nhận');
    assert.deepEqual([game.state().cash, game.state().monitor], [3780, 'sold']);
    assert.equal(game.has('Bán màn · nhận'), false);
    game.click('Đi Phòng trọ');
    const before = game.state();
    game.click('Rút tiền khả dụng');
    const after = game.state();
    assert.equal(after.cash - before.cash, before.bank - after.bank);
    assert.ok(after.cash >= 4000);
    game.click('Ngủ đến 08:00');
    game.click('Đi Sảnh nhà');
    game.click('Trả $40 tiền thuê');
    assert.equal(game.state().cash, after.cash - 4000);
  }],
  ['PT-05', 'Insufficient cash allows extension to day 10; no wallet debit', () => {
    const game = openGame();
    game.click('Ngủ đến 08:00');
    game.click('Đi Sảnh nhà');
    assert.equal(game.has('Trả $40 tiền thuê'), false);
    game.click('Xin hẹn đến ngày 10');
    game.click('Khép sổ buổi sáng');
    const saved = openGame(game.storage).state();
    assert.deepEqual([saved.cash, saved.rent, saved.ended], [1800, 'extended', true]);
  }],
  ['PT-06', 'An incomplete save falls back to a playable fresh session', () => {
    const storage = new Map([['marginbay-lid-playtest-v1', '{"at":"room"}']]);
    const game = openGame(storage);
    assert.deepEqual([game.state().cash, game.state().bank, game.state().t], [1800, 1400, 930]);
  }],
];

let failed = 0;
for (const [id, description, run] of cases) {
  try {
    run();
    console.log(`PASS ${id} ${description}`);
  } catch (error) {
    failed += 1;
    console.error(`FAIL ${id} ${description}\n  ${error.message}`);
  }
}
console.log(`MARGIN BAY PROTOTYPE QA (${ref}): ${cases.length - failed} passed, ${failed} failed`);
process.exitCode = Number(failed > 0);
