"""从项目目录执行，使用本地 Chromium 验证全部结算组合。"""
import sys
import shutil
from playwright.sync_api import sync_playwright

with sync_playwright() as p:
    browser = p.chromium.launch(executable_path=shutil.which('chromium'))
    page = browser.new_page(viewport={"width":1280,"height":820})
    errors = []
    page.on('pageerror',lambda e: errors.append(str(e)))
    page.goto(sys.argv[1] if len(sys.argv)>1 else 'http://localhost:3000/')
    for hp in [500,85,40]:
        page.select_option('#hp',str(hp))
        for mode in range(4):
            for key, bit in [('echo',1),('link',2)]:
                button = page.locator('#'+key)
                if (button.get_attribute('aria-pressed')=='true') != bool(mode & bit):
                    button.click()
            expected = min(hp,130 if mode&1 else 65)+(99 if mode&2 else 33)
            assert int(page.inner_text('#score'))==expected
    page.click('#play')
    page.wait_for_function("document.getElementById('score').textContent==='139'")
    page.set_viewport_size({'width':375,'height':800})
    assert page.evaluate('document.documentElement.scrollWidth<=innerWidth')
    page.click('a')
    assert 'Q144' in page.inner_text('body')
    assert not errors,errors
    print('12 combinations, playback, mobile width and links OK')
    browser.close()
