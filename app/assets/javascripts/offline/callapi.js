function stageApiOutput(apiName,url,json){
    callApi(url,json,function(output){
      var api = {
        apiName: apiName,
        url: url,
        output : output
      };
      if (output.id) { 
        api._id = output.id
      }else {
        api._id = apiName
      }
      var db = new PouchDB('api');
      db.put(api, function callback(err, result) {
          if (!err) {
            console.log('Successfully staged ' + apiName );
          }else {
            console.log('Didnot stage ' + apiName );
          }
        });
    })
}

function stageApiInput(apiName,url,json,allPkgs,cb,action,lcb,hcb,spc,shpr, sslpc){
    var db = new PouchDB('api');
    var allPkg = new PouchDB('allPkg');
    var pkgData = json[3];
    var pkgNo = pkgData.value;
    var beeper = document.getElementById('beep');
    var m_no = json[2].value;
    var allPkgCount = allPkgs.length;
    var allPkgs = allPkgs;
    var scanned_by_lr_number = false;
    var pkg_record = _.where(allPkgs, {_id: pkgNo})[0];
    if(pkg_record == undefined){
      pkg_record = _.where(allPkgs, {lr_number: pkgNo})[0];
      if(pkg_record != undefined){scanned_by_lr_number = true;}
    }
    if(pkg_record != undefined && json[4] != undefined && json[4].name == "lr_id"){
      json[4].value = pkg_record['lr_id']
    }
    var loc = action.match('/load_trailer_by_package_scan') ? pkg_record['unloading_branch'] : pkg_record['delivery_hub']
    var hold = pkg_record['hs'];
    var shipper = pkg_record['shipper_name']
    var api = {
      apiName: apiName,
      url: url,
      input: json,
      m_no: m_no
   };

    if (action.match('/load_trailer_by_package_scan')) {
      if (!scanned_by_lr_number){
           allPkg.find({
               selector: {  _id: {$eq: pkgNo}, status: {$eq: 'loaded'} }
            }).then(function(result){
              if (result.docs.length != 0)
             {
                package_already_loaded_or_unloaded_error_handle(pkgNo, action);
             }
             else
             {
                stage_package_load_or_unload(db, api, pkgNo, allPkgs, allPkgCount, cb, action, loc, hold, scanned_by_lr_number, apiName, lcb,hcb,spc, shpr, shipper, sslpc);
                      beeper.play();
             }
            });
         }else{
                 allPkg.createIndex({
                  index: {fields: ['lr_number','status']}
                  }).then(function () {
                      allPkg.find({
                  selector: {  lr_number: {$eq: pkgNo}, status: {$eq: 'loaded'} }
                 }).then(function(result){
                   if(result.docs.length == 0){
                      stage_package_load_or_unload(db, api, pkgNo, allPkgs, allPkgCount, cb, action, loc, hold, scanned_by_lr_number, apiName, lcb,hcb,spc, shpr, shipper, sslpc);
                      beeper.play();
                  } else{
                    package_already_loaded_or_unloaded_error_handle(pkgNo, action);
                  }
               });
              });
           }
    } else if (action.match('/unload_trailer_by_package_scan')) {
      if (!scanned_by_lr_number){
           allPkg.find({
               selector: {  _id: {$eq: pkgNo}, status: {$eq: ''} }
            }).then(function(result){
              if (result.docs.length != 0)
             {
                package_already_loaded_or_unloaded_error_handle(pkgNo, action);
             }
             else
             {
                stage_package_load_or_unload(db, api, pkgNo, allPkgs, allPkgCount, cb, action, loc, hold, scanned_by_lr_number, apiName, lcb,hcb,spc, shpr, shipper, sslpc);
                      beeper.play();
             }
            });
         }
        else{
                 allPkg.createIndex({
                  index: {fields: ['lr_number','status']}
                  }).then(function () {
                      allPkg.find({
                  selector: {  lr_number: {$eq: pkgNo}, status: {$eq: ''} }
                 }).then(function(result){
                   if(result.docs.length == 0){
                      stage_package_load_or_unload(db, api, pkgNo, allPkgs, allPkgCount, cb, action, loc, hold, scanned_by_lr_number, apiName, lcb,hcb,spc, shpr, shipper, sslpc);
                      beeper.play();
                  } else{
                    package_already_loaded_or_unloaded_error_handle(pkgNo, action);
                  }
               });
              });
         }
    }
}

function package_already_loaded_or_unloaded_error_handle(pkgNo, action){
   if (action.match('/load_trailer_by_package_scan')) {
   beeper.play();
             var count = 1
             beeper.onended = function() {
            if(count <= 1){
              count++;
              this.play();
            }
           };
          setTimeout(function(){
            if(typeof alertify != 'undefined'){alertify.alert(pkgNo + ' : Package already loaded')}
            else{alert(pkgNo + ' : Package already loaded')}
          }, 1000);

    }
    else
    {
        beeper.play();
          var count = 1
          beeper.onended = function() {
            if(count <= 1){
              count++;
              this.play();
            }
          };
          setTimeout(function(){
            if(typeof alertify != 'undefined'){alertify.alert(pkgNo + ' : Package already unloaded')}
            else{alert(pkgNo + ' : Package already unloaded')}
          }, 1000); 
    }
}

function stage_package_load_or_unload(db, api, pkgNo, allPkgs, allPkgCount, cb, action, loc, hold, scanned_by_lr_number, apiName, lcb,hcb,spc,shpr,shipper, sslpc){
  if (action.match('/load_trailer_by_package_scan')) {
  db.post(api, function callback(err, result) {
         if (!err) {
          console.log('Successfully staged load ' + apiName );
         }else{
         console.log('Didnot stage load ' + apiName );
          }
      });
    if (pkgNo != "") {
     updatePackageRecord(pkgNo, allPkgCount, cb, action, sslpc);
    lcb(loc); hcb(hold); spc(scanned_by_lr_number, _.where(allPkgs, {lr_number: pkgNo}),shpr(shipper));
   }
  }
  else
  {
      db.post(api, function callback(err, result) {
            if (!err) {
              console.log('Successfully staged unload ' + apiName );
            }else{
              console.log('Didnot stage unload ' + apiName );
            }
          });
          if (pkgNo != "") {
            updatePackageRecord(pkgNo, allPkgCount, cb, action, sslpc);
            lcb(loc); hcb(hold); spc(scanned_by_lr_number, _.where(allPkgs, {lr_number: pkgNo})); 
            if(shpr != undefined){
              shpr(shipper); 
            }
          }
     }
}

function updatePackageRecord(pkgNo, allPkgCount, cb, action, sslpc){
  var allPkg = new PouchDB('allPkg');
  if (action.match('/load_trailer_by_package_scan')) {
    allPkg.find({
      selector: {  _id: {$eq: pkgNo}, status: {$eq: ''} }
    }).then(function (result){
      if (result.docs.length != 0)
      {
       update_package_record_load_or_unload(allPkg, result, cb, allPkgCount, action )
       updateScannedPkgsData(sslpc, result.docs[0].lr_number);
      }
      else
      {
      allPkg.find({
        selector: {  lr_number: {$eq: pkgNo}, status: {$eq: ''} }
      }).then(function (result){
        update_package_record_load_or_unload(allPkg, result, cb, allPkgCount, action )
        updateScannedPkgsData(sslpc, pkgNo);
      });
    }
    });
  } else if (action.match('/unload_trailer_by_package_scan')) {
      allPkg.find({
        selector: {  _id: {$eq: pkgNo}, status: {$eq: 'loaded'} }
      }).then(function (result){
        if (result.docs.length != 0)
        {
         update_package_record_load_or_unload(allPkg, result, cb, allPkgCount, action )
         updateScannedPkgsData(sslpc, result.docs[0].lr_number);
        }
        else
        {
        allPkg.find({
          selector: {  lr_number: {$eq: pkgNo}, status: {$eq: 'loaded'} }
        }).then(function (result){
          update_package_record_load_or_unload(allPkg, result, cb, allPkgCount, action )
          updateScannedPkgsData(sslpc, pkgNo);
        });
      }
    });
  }
}

function getPendingScanPkgsData(cb){
  allPkg = new PouchDB('allPkg');
  allPkg.find({
    selector: {_id: {$exists: true}, lr_number: {$exists: true}}
  }).then(function (result){
      cb(result.docs);
    });
}

function updateScannedPkgsData(cb, _lr_number){
  allPkg = new PouchDB('allPkg');
   allPkg.createIndex({
     index: {fields: ['lr_number']}
   }).then(function () {
    allPkg.find({
      selector: {  lr_number: {$eq: _lr_number} }
    }).then(function (result){
        cb(result.docs, _lr_number);
    });
  });
}

 function update_package_record_load_or_unload(allPkg, result, cb, allPkgCount, action )
 {
   if (action.match('/load_trailer_by_package_scan')) {
    data_length = result.docs.length;
    result.docs.forEach(function(doc){
       if (doc != undefined) {
        var ndoc = {
                    _id: doc._id.toString(),
                    _rev: doc._rev,
                    lr_number: doc.lr_number,
                    destination_code: doc.destination_code,
                    weight: doc.weight,
                    actual_weight: doc.actual_weight,
                    unloading_branch: doc.unloading_branch,
                    delivery_hub: doc.delivery_hub,
                    status: 'loaded'
                  };

        allPkg.put(ndoc, function callback(err, result) {
        if (!err) {
            console.log('Successfully updated load!!!');
            lpkgs_count = lpkgs_count + 1;
            return getLoadedCount(cb, allPkgCount, action);
          } else {
            console.log('Failed to updated load!!! - ' + err);
            return getLoadedCount(cb, allPkgCount, action);
          }
        })
      } else {
        console.log('Load: Nothing to update!');
        return getLoadedCount(cb, allPkgCount, action);
      }

      });
   }
   else{
        result.docs.forEach(function(doc){
           if (doc != undefined) {
            var ndoc = {
                        _id: doc._id.toString(),
                        _rev: doc._rev,
                        lr_number: doc.lr_number,
                        destination_code: doc.destination_code,
                        weight: doc.weight,
                        actual_weight: doc.actual_weight,
                        unloading_branch: doc.unloading_branch,
                        delivery_hub: doc.delivery_hub,
                        status: ''
                      };

            allPkg.put(ndoc, function callback(err, result) {
            if (!err) {
                console.log('Successfully updated unload!!!');
                lpkgs_count = lpkgs_count - 1;
                 return getLoadedCount(cb, allPkgCount, action);
              } else {
                console.log('Failed to updated unload!!! - ' + err);
                return getLoadedCount(cb, allPkgCount, action);
              }
            })
          } else {
            console.log('Unload: Nothing to update!');
            return getLoadedCount(cb, allPkgCount, action);
          }

        });
    }
 }

function stageApiInputPackages(all_pkgs, cb, action, lc){
  var allPkg = new PouchDB('allPkg');
  var db = new PouchDB('api');
  db.find({
        selector : {apiName : {'$exists' : true}, input : {'$exists' : true} , url : {'$exists' : true}, m_no : {'$exists' : true}  }
      }).then(function (result){
      if (result.docs.length == 0) {
        new PouchDB('allPkg').destroy().then(function () {
          return new PouchDB('allPkg');
        }).then(function (allPkg) {
          allPkg.bulkDocs(all_pkgs).then(function () {
            return allPkg.allDocs({include_docs: true});
          }).then(function (result) {
            return getLoadedCount(cb, all_pkgs.length, action, lc);
          }).catch(function (err) {
            console.log(err);
          });
        });
      } else {
        return getLoadedCount(cb, all_pkgs.length, action, lc);
      }
  });
}

function getLoadedCount(cb, all_pkgs_count, action, lc){
  if (lpkgs_count != null){
    cb(lpkgs_count, all_pkgs_count, action);
  }
  else{
  var allPkg = new PouchDB('allPkg');
      allPkg.find({
        selector: {_id: {$exists: true}, status: {$eq: 'loaded'}}
      }).then(function (result){
        lc(result.docs.length);
        cb(result.docs.length, all_pkgs_count, action);
     });
  }
}

function forceFlushLocal(){
  var db = new PouchDB('api');
  var allPkg = new PouchDB('allPkg');
  console.log('deleting api and allPkg');
  allPkg.destroy();
  db.destroy().then(function (response) {
    console.log('PouchDB deleted!');
    // location.reload();
  }).catch(function (err) {
    console.log('error!! - ' + err);
  });
}

function forceFlushLocalUnknownPkgs(){
  var db = new PouchDB('api');
  var ukpkg = new PouchDB('unknownPkg');
  console.log('Deleting Api and UnknownPkg DB');
  ukpkg.destroy();
  db.destroy().then(function (response) {
    console.log('UnknownPkg DB deleted!');
    location.reload();
  }).catch(function (err) {
    console.log('error!! - ' + err);
  });
}

function forceFlushLocalFuturePkgs(){
  var futurepkg = new PouchDB('futurePkg');
  console.log('FuturePkg DB');
  futurepkg.destroy();
  db.destroy().then(function (response) {
    console.log('FuturePkg DB deleted!');
    location.reload();
  }).catch(function (err) {
    console.log('error!! - ' + err);
  });
}


function callStagedApis(csrf_ensure_json, onSuccessCallback,onFailuresCallback) { 
    var db = new PouchDB('api');
    //var allPkg = new PouchDB('allPkg');
    db.find({selector : {apiName : {'$exists' : true}, input : {'$exists' : true} , url : {'$exists' : true}  }}).then(function(result){
      var outputs=[] ;
      var errors=[];
      if(result.docs.length > 0) {
      // result.docs.forEach(function(doc){
          // callApi(csrf_ensure_json, doc.url,doc.input, function(out){
            var doc_url = result.docs.map(function(key) { return key['url'] })[0]
            var doc_input = result.docs.map(function(key) { return key['input'] })
            callApi(csrf_ensure_json, doc_url, doc_input, function(out){
            //console.log("Url:" + doc.url.toString() + ", Input:" + JSON.stringify(doc.input) + ", Output:" + JSON.stringify(out)); 
            outputs.push({ output: out });
            //db.remove(doc);
            db.destroy();
          },function(astatus,errorThrown){
            errors.push({message : astatus + ":" + errorThrown});
          });
      // });
      }

      if (onFailuresCallback && errors.length > 0 )  {
        onFailuresCallback(errors);
      }
      if (onSuccessCallback && (result.docs.length <= 0 || outputs.length > 0) ) {
        onSuccessCallback(outputs);
      }
    }).catch(function(err){
       onFailuresCallback([{message : err}]);
    });
}

// function callApi(csrf_ensure_json, url,maybejson,onSuccess, onFailure) {
// callApi(csrf_ensure_json, doc.url,doc.input, function(out)
function callApi(csrf_ensure_json, doc_url, doc_input, onSuccess, onFailure) { 
  csrf_old = doc_input[0].find(function(nv){
     return nv.name == 'authenticity_token'
  }); 
  csrf_new = csrf_ensure_json.find(function(nv){
     return nv.name == 'authenticity_token'
  }); 
  csrf_old.value = csrf_new.value;

  var input = ''; 
  var myJsonString = JSON.stringify(doc_input);

  doc_input[0].forEach(function(nv){
    if (input != ''){
      input += '&' ;
    }
    input = input + nv.name + '=' + encodeURIComponent(nv.value) ;
  });

  $.ajax ({
      type: 'POST' ,
      url: doc_url,
      data: input+'&'+'murl='+doc_url+'&'+'data='+myJsonString ,
      //contentType: "application/x-www-form-urlencoded;charset=ISO-8859-15",
      dataType: "json",
      success : function(output,status){
                  if (onSuccess) { 
                    onSuccess(output); 
                  }
                },
      error : function(jqxhr, a_status, errorThrown){ 
                  if (onFailure){ 
                    onFailure(a_status,errorThrown);
                  }
               }, 
      //dataType : 'json', 
      async: false});
}

(function(){
  var db = new PouchDB('api'); 
  db.createIndex({ index:  { fields: ["apiName"] } });
})();