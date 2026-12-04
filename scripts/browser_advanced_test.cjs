const {chromium}=require('playwright');
const assert=require('node:assert/strict');
(async()=>{
 const base=process.env.VMS_API_URL || 'http://localhost:9001/api';
 const token='BROWSER-ADV-'+Date.now();
 const browser=await chromium.launch({...(process.env.CHROME_PATH ? {executablePath:process.env.CHROME_PATH} : {}),headless:true,args:['--no-sandbox','--disable-dev-shm-usage']});
 const page=await browser.newPage({viewport:{width:1440,height:1150}});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 const api=async(method,path,data)=>{const r=await fetch(base+path,{method,headers:{'Content-Type':'application/json'},body:data?JSON.stringify(data):undefined});assert.ok(r.ok,method+' '+path+' '+r.status);return r.status===204?null:r.json()};
 const vehicle=await api('POST','/vehicles',{vehicleNumber:token,vehicleType:'CAR',brand:'Browser',model:'Runtime',fuelType:'PETROL',status:'ACTIVE'});
 let driver;
 async function type(locator,value){await locator.click();await page.waitForTimeout(150);await page.keyboard.press('ControlOrMeta+A');await page.waitForTimeout(60);await page.keyboard.type(value,{delay:25});await page.keyboard.press('Tab');await page.waitForTimeout(80);}
 async function click(name){await page.getByRole('button',{name,exact:true}).last().click();}
 async function chooseVehicle(){
   await click('Choose vehicle');
   await type(page.getByRole('textbox').last(),token);
   await click('Search vehicles');
   await page.getByRole('button',{name:new RegExp('^'+token)}).click();
   await page.getByRole('alertdialog').waitFor({state:'detached'});
 }
 async function save(name,path,method){
   const pending=page.waitForResponse(r=>r.url()===base+path && r.request().method()===method);
   await click(name);const response=await pending;assert.ok(response.ok(),await response.text());
   const data=await response.json();await page.getByRole('alertdialog').waitFor({state:'detached'});return data;
 }
 try{
   await page.goto(process.env.VMS_WEB_URL || 'http://localhost:8000',{waitUntil:'domcontentloaded'});
   await page.waitForSelector('flt-semantics-placeholder',{state:'attached'});await page.locator('flt-semantics-placeholder').evaluate(e=>e.click());
   await click('Drivers');await click('Add driver');
   await type(page.getByRole('textbox',{name:'Full name *',exact:true}),token);
   await type(page.getByRole('textbox',{name:'Phone *',exact:true}),'01700000000');
   await type(page.getByRole('textbox',{name:'License number *',exact:true}),token+'-LIC');
   driver=await save('Save driver','/drivers','POST');
   console.log('PASS: driver registration UI');
   await click('Assign');
   await type(page.getByRole('textbox').last(),token);
   await click('Search vehicles');
   await page.getByRole('button',{name:new RegExp('^'+token)}).click();
   await page.getByRole('alertdialog').waitFor({state:'detached'});
   await page.waitForTimeout(400);
   assert.equal((await api('GET','/vehicles/'+vehicle.id)).driverName,token);
   console.log('PASS: driver-to-vehicle assignment UI');
   await click('Edit');
   await type(page.getByRole('textbox',{name:'Phone *',exact:true}),'01800000000');
   await save('Save driver','/drivers/'+driver.id,'PUT');
   assert.equal((await api('GET','/vehicles/'+vehicle.id)).driverPhone,'01800000000');
   console.log('PASS: driver edit syncs assigned vehicle');
   await click('Maintenance');await chooseVehicle();await click('Add service');
   await type(page.getByRole('textbox',{name:'Work performed *',exact:true}),'Browser oil service');
   await type(page.getByRole('textbox',{name:'Service provider',exact:true}),'Browser Garage');
   await type(page.getByRole('textbox',{name:'Notes',exact:true}),'Browser inspection complete');
   await type(page.getByRole('textbox',{name:'Cost (BDT)',exact:true}),'1234.50');
   const record=await save('Save','/vehicles/'+vehicle.id+'/maintenance','POST');
   assert.equal(record.notes,'Browser inspection complete');assert.equal(record.maintenanceType,'ROUTINE_SERVICE');
   console.log('PASS: maintenance type, notes and cost saved through UI');
   await click('Edit record');
   await type(page.getByRole('textbox',{name:'Notes',exact:true}),'Updated browser notes');
   await save('Save','/maintenance/'+record.id,'PUT');
   assert.equal((await api('GET','/vehicles/'+vehicle.id+'/maintenance'))[0].notes,'Updated browser notes');
   console.log('PASS: maintenance history editing UI');
   await click('Documents');await chooseVehicle();
   for(const [category,label] of [['TAX_TOKEN','Tax Token'],['FITNESS_CERTIFICATE','Fitness Certificate']]){
     const picker=page.waitForEvent('filechooser');await click('Upload file');
     await (await picker).setFiles({name:category.toLowerCase()+'.pdf',mimeType:'application/pdf',buffer:Buffer.from('%PDF-1.4\n% browser upload\n')});
     await page.getByRole('button',{name:'Document type Registration',exact:true}).click();
     await page.getByRole('menuitem',{name:label,exact:true}).click();
     const doc=await save('Upload','/vehicles/'+vehicle.id+'/documents','POST');
     assert.equal(doc.type,category);
   }
   assert.equal((await api('GET','/vehicles/'+vehicle.id+'/documents')).length,2);
   console.log('PASS: Tax Token and Fitness Certificate uploads through browser file picker');
   await click('Dashboard');
   await page.getByRole('group',{name:/Maintenance summary Total service cost: 1234.50 BDT/}).waitFor();
   await page.screenshot({path:require('node:path').join(__dirname,'../validation/dashboard-tested.png'),fullPage:true});
   console.log('PASS: dashboard reflects database-backed maintenance spending');
   await click('Fleet');
   const combo=page.getByRole('button',{name:'Sort vehicles by Date added',exact:true});
   await combo.click();await page.getByRole('menuitem',{name:'Brand',exact:true}).click();
   const sorting=page.waitForRequest(r=>r.url().includes('/vehicles?')&&r.url().includes('sortBy=brand')&&r.url().includes('direction=asc'));
   await page.getByRole('button',{name:'Descending — switch to ascending',exact:true}).click();
   await sorting;
   console.log('PASS: browser sorting controls request server-side ordering');
   assert.deepEqual(errors,[]);
   console.log('PASS: Assignment 2 advanced browser workflows without JavaScript errors');
 }catch(e){console.log(await page.locator('body').ariaSnapshot());await page.screenshot({path:require('node:path').join(__dirname,'../validation/browser-advanced-failure.png'),fullPage:true});throw e;}
 finally{if(driver)await api('DELETE','/drivers/'+driver.id);await api('DELETE','/vehicles/'+vehicle.id);await browser.close();}
})();
