const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {chromium} = require('playwright');
(async () => {
 const origin=process.argv[2], out=process.argv[3];
 fs.mkdirSync(out,{recursive:true});
 const browser=await chromium.launch({executablePath:process.env.CHROMIUM??'/usr/bin/chromium'});
 try {
  const page=await browser.newPage({ignoreHTTPSErrors:true,viewport:{width:1440,height:900}});
  const errors=[]; page.on('pageerror',e=>errors.push(String(e)));
  await page.goto(origin);
  await page.locator('flt-semantics-placeholder').waitFor({state:'attached'});
  await page.locator('flt-semantics-placeholder').dispatchEvent('click');
  await page.getByRole('button',{name:'KEYU',exact:true}).click();
  assert.equal(await page.getByRole('button',{name:'互动设置',exact:true}).count(),0);
  await page.getByRole('button',{name:'更多',exact:true}).click();
  await page.getByText('学习与规划',{exact:true}).waitFor();
  await page.getByText('账号与数据',{exact:true}).waitFor();
  assert.equal(await page.getByRole('button',{name:/像素房间|像素大厅|互动像素植物/}).count(),0);
  await page.getByRole('button',{name:/专注计时/}).hover();
  await page.screenshot({path:path.join(out,'tools-desktop.png')});
  await page.setViewportSize({width:390,height:844});
  await page.getByRole('button',{name:/专注计时/}).click();
  await page.getByText('准备开始',{exact:true}).waitFor();
  assert.deepEqual(errors,[]);
 } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
