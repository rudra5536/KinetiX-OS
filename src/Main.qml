import QtQuick
import QtCore

Window {
 id: win
 width: 1280; height: 720; visible: true; color: "#050810";title:"KinetiX OS"
 property int page: 0
 property int sel: 0
 property int row: 0
 property bool menu: false
 property bool playing: false
 property bool lost: false
 property bool intro: true
 property int score: 0
 property real pos: 0
 property int direction: 1
 property int choice: 0
 property int player: 0
 property string statusText: "Collecting system data"
 property string clock: Qt.formatTime(new Date(),"hh:mm")
 property string notice: ""
 property var titles: ["Eclipse","Ember","Afterglow","Verdant","Solstice"]
 property var modes: ["First light","Rapid fire","Narrow band","Variable speed","Final orbit"]
 property var colors: ["#84e5ff","#ff9a75","#e1b2ff","#87ffbd","#ffd486"]
 property var pages: ["Home","Library","Store","Settings"]
 property string modal:"login"
 property var sys:({name:"Rudra",storage:"Connecting",free:0,locked:false,platform:"Fedora Linux 45"})
 property string pin:""
 property int picked:0
 property int number:0
 property int tab:0
 property int item:0
 property string ask:""
 property bool busy:false
 property bool ready:sys.storage!=="Connecting"
 property var shots:[]
 property int photo:0
 property bool recording:false
 property bool grabbing:false
 property int frame:0
 property var frames:[]
 property int playhead:0
 property bool replaying:false
 property int startAt:0
 property int endAt:0
 function saveVideo(){
    if(!frames.length){toast("Press F9 during play to start recording");return}
    let data=modal==="replay"?frames.slice(startAt,endAt+1):frames
    api("video",{frames:data},j=>toast("Saved "+j.clip))
 }
 function record(){
   if(recording){recording=false;saveVideo();return}
   if(!playing){toast("Start a game before recording");return}
   frames=[];frame=0;recording=true;toast("Capturing the last 30 seconds   /   F9 to save")
 }
 function replay(){
    if(!frames.length){toast("Record a game with F9 first");return}
    recording=false;startAt=0;endAt=frames.length-1;playhead=0;modal="replay";replaying=true
 }
 Timer{interval:200;running:playing&&!menu&&!modal&&recording&&!grabbing;repeat:true
    onTriggered:{
       grabbing=true
       let id=frame,owner=player
       let name=StandardPaths.writableLocation(StandardPaths.HomeLocation)+"/frame-"+owner+"-"+id+".jpg"
       if(!stage.grabToImage(r=>{
          grabbing=false
          if(owner!==player||!recording)return
          if(!r.saveToFile(name)){recording=false;toast("Capture failed");return}
          frames=frames.concat([id]).slice(-150);frame=(id+1)%150
       },Qt.size(640,360)))grabbing=false
    }
 }
 Timer{interval:200;running:modal==="replay"&&replaying;repeat:true;onTriggered:playhead=playhead>=endAt?startAt:playhead+1}

 property string profileName:player===0?sys.name:"Guest"
 property string entry:sys.locked?"unlock":"enroll"
 property string net:"Offline"
 property var saved:JSON.parse(prefs.sessions)
 property string slot:player+"-"+sel
 property int xp:bests.slice(player*5,player*5+5).reduce((s,v)=>s+(v>=1?10:0)+(v>=5?50:0)+(v>=10?100:0)+(v>=20?200:0),0)
 property var categories:["Play","Display","Storage","People","System"]
 property var lists:[
   ["Frame cap","Quick Resume","My trophies","Capture screen","Gallery","Recent alerts"],
   ["Reduced motion","High contrast","Quiet alerts","Accent","Panel opacity","Large text"],
   ["Refresh capacity","Back up scores","Restore scores","Verdant","Solstice","Clear resume slots"],
   ["Switch player","Link website","Refresh store","Player level","XP target"],
   ["System info","Refresh portal","Tutorial","Restart","Power off"]]
 property var detail:[
   [fps+" FPS",prefs.resume?"On":"Off",xp+" XP","F8",shots.length+" recent",events.length+" items"],
   [prefs.reduce?"On":"Off",prefs.contrast?"On":"Off",prefs.quiet?"On":"Off",["Auto","Cyan","Coral","Lilac","Mint","Gold"][prefs.theme],prefs.glass+"%",prefs.large?"On":"Off"],
   [sys.free+" MiB free",sys.backup?"Ready":"No backup disk",sys.backup?"Ready":"No backup disk",prefs.green?"Remove":"Get",prefs.gold?"Remove":"Get","This player"],
   [profileName,sys.linked?"Linked":"Enter code",net,"Level "+(1+Math.floor(xp/100)),Math.min(xp,250)+" / 250 XP"],
   ["0.2",net,"Controls","Confirm","Confirm"]]
 property var events:JSON.parse(player===0?prefs.alerts:prefs.guestAlerts)
 property var caps:JSON.parse(prefs.caps)
 property int fps:caps[sel]
 property string titleText:""
 property string bodyText:""
 function api(op,p,done,quiet){
   let r=new XMLHttpRequest()
   r.open("POST","http://127.0.0.1:47823/"+op)
   r.setRequestHeader("Content-Type","application/json")
   r.onreadystatechange=function(){
     if(r.readyState!==4)return
     let j={error:"Console service is starting"}
     try{if(r.status===200) j=JSON.parse(r.responseText)}catch(e){}
     busy=false
     if(j.error){if(!quiet)toast(j.error);return}
     done(j)
   }
   r.send(JSON.stringify(p))
 }
 function refresh(){api("info",{},j=>sys=j,true)}
 function catalog(show){
   api("catalog",{},j=>{published=j.published;linked=true;net=j.ms+" ms";if(show)toast("Catalog refreshed")},!show)
 }
 function gallery(){api("list",{},j=>shots=j.shots,true)}
 function signin(k){
   if(busy||!ready)return
   if(k==="guest"){busy=true;api(k,{},j=>welcome(1));return}
   modal=k;pin="";number=0
 }
 function welcome(p){
   player=p;lost=false;modal="";pin="";menu=false;page=0;playing=false;gallery();catalog(false)
   if(!prefs.taught){tutorial();prefs.taught=true}
 }
 function digit(i){
   if(busy||!ready)return
   if(i===10){pin=pin.slice(0,-1);return}
   if(i===11){modal=modal==="pair"?"":"login";pin="";return}
   pin+=String((i+1)%10)
   if(pin.length===6){
     let code=pin;pin="";busy=true
     api(modal,{pin:code},j=>{sys=j;if(modal==="pair"){modal="";toast("Linked to "+j.name)}else welcome(0)})
   }
 }
 function info(t,b){titleText=t;bodyText=b;modal="info"}
 function tutorial(){info("Ready to play","Left / Right    Browse games        Up    Select a tab\n\nEnter    Play or hit the target      Esc    Back or suspend\n\nM    Quick menu        F8    Capture screen\n\n"+sys.storage+"   /   "+(sys.storage==="Live RAM"?"Changes clear on shutdown.":"Local saves enabled."))}
 function trophy(v){return v>=20?"Platinum":v>=10?"Gold":v>=5?"Silver":v>=1?"Bronze":"Unranked"}
 function pauseGame(){
   if(!playing)return
   if(recording){recording=false;saveVideo()}
   let h=JSON.parse(prefs.sessions)
   if(prefs.resume&&!lost)h[slot]=[pos,target,score,direction]
   else delete h[slot]
   prefs.sessions=JSON.stringify(h);prefs.sync();playing=false;lost=false
 }
 function capture(){
   menu=false
   let file=StandardPaths.writableLocation(StandardPaths.HomeLocation)+"/capture-"+player+"-"+Date.now()+".png"
   stage.grabToImage(r=>{if(r.saveToFile(file)){gallery();toast("Screenshot saved")}else toast("Could not save screenshot")},Qt.size(1280,720))
 }
 function confirm(action){ask=action;modal="confirm"}
 function apply(){
   modal=""
   if(ask==="Power off"||ask==="Restart"){
      pauseGame();prefs.sync()
      api(ask==="Restart"?"restart":"stop",{},j=>{if(j.ok)Qt.quit()});return
   }
   if(ask==="Restore scores"){
     api("restore",{},j=>{let a=bests.slice();for(let n=0;n<5;n++)a[player*5+n]=j.data[n];prefs.history=JSON.stringify(a);toast("Scores restored")});return
   }
   if(ask==="Clear resume slots"){
     let h=JSON.parse(prefs.sessions);for(let i=0;i<5;i++)delete h[player+"-"+i]
     prefs.sessions=JSON.stringify(h);toast("Resume slots cleared");return
   }
   if(ask==="Remove Verdant")prefs.green=false
   if(ask==="Remove Solstice")prefs.gold=false
 }
 function option(i){
   item=i
   if(tab===0){
     if(i===0){let a=caps.slice();a[sel]=fps===60?30:fps===30?45:60;prefs.caps=JSON.stringify(a)}
     if(i===1)prefs.resume=!prefs.resume
     if(i===2)info("Trophies    /    "+xp+" XP",titles.map((n,a)=>n+"       "+trophy(bests[player*5+a])+"    /    Best "+bests[player*5+a]).join("\n")+"\n\nBronze 1    Silver 5    Gold 10    Platinum 20")
     if(i===3)capture()
     if(i===4){if(shots.length){modal="gallery";photo=0}else toast("Use F8 to capture a screen")}
     if(i===5)info("Recent alerts",events.join("\n")||"No alerts yet")
   }
   if(tab===1){
     if(i===0)prefs.reduce=!prefs.reduce
     if(i===1)prefs.contrast=!prefs.contrast
     if(i===2)prefs.quiet=!prefs.quiet
     if(i===3)prefs.theme=(prefs.theme+1)%6
     if(i===4)prefs.glass=prefs.glass===100?70:prefs.glass+10
     if(i===5)prefs.large=!prefs.large
   }
   if(tab===2){
     if(i===0)refresh()
     if(i===1)api("backup",{data:bests.slice(player*5,player*5+5)},j=>toast("Backup saved"))
     if(i===2)confirm("Restore scores")
     if(i===3||i===4){if(installed[i])confirm("Remove "+titles[i]);else{selectPage(2);sel=i}}
     if(i===5)confirm("Clear resume slots")
   }
   if(tab===3){
     if(i===0)swap()
     if(i===1){if(player!==0)toast("Use the owner profile");else signin("pair")}
     if(i===2)catalog(true)
     if(i>2)optionTrophy()
   }
   if(tab===4){
     if(i===0)info("KinetiX OS   /   0.2",sys.platform+"\n\n"+statusText+"\n\n"+sys.storage+"     /     "+sys.free+" MiB available\n\nStore     /     "+net)
     if(i===1)catalog(true)
     if(i===2)tutorial()
     if(i>=3)confirm(i===3?"Restart":"Power off")
   }
   prefs.sync()
 }
 function optionTrophy(){tab=0;option(2)}
 function swap(){recording=false;frames=[];notice="";shots=[];pauseGame();selectPage(0);api("logout",{},j=>{});picked=0;modal="login";refresh()}
 function modalKey(k){
    let dx=k==="left"?-1:k==="right"?1:0,dy=k==="up"?-1:k==="down"?1:0
    if(modal==="replay"){
      if(dx){replaying=false;playhead=Math.max(0,Math.min(frames.length-1,playhead+dx))}
      if(k==="up"&&playhead<=endAt)startAt=playhead
      if(k==="down"&&playhead>=startAt)endAt=playhead
      if(k==="ok")replaying=!replaying
      if(k==="record"){saveVideo();modal=""}
      if(k==="back")modal=""
    }else if(modal==="login"){
      if(dx||dy)picked=1-picked
      if(k==="ok")signin(picked?"guest":entry)
    }else if(["pair","unlock","enroll"].indexOf(modal)>=0){
      number=(number+dx+3*dy+12)%12
      if(k==="ok")digit(number)
      if(k==="back")digit(pin.length?10:11)
      if(/^[0-9]$/.test(k))digit((Number(k)+9)%10)
    }else if(modal==="gallery"&&dx)photo=(photo+dx+shots.length)%shots.length
    else if(modal==="confirm"&&k==="ok")apply()
    else if(k==="back"||k==="ok")modal=""
 }

 property var options:["Resume / Close","Settings","Save screenshot","Switch player","Return home"]
 property var values:["","", "F8",profileName,""]
 property color accent:colors[prefs.theme===0?sel:prefs.theme-1]
 property real gap: [0.16,0.15,0.085,0.14,0.08][sel]
 property real target: .5
 property var installed: [true,true,true,prefs.green,prefs.gold]
 property var bests: JSON.parse(prefs.history)
 property int best: bests[player*5+sel]
 Settings {id:prefs; location:StandardPaths.writableLocation(StandardPaths.HomeLocation)+"/.kinetix-preview.ini"
    property string guestAlerts:"[]"
    property string alerts:"[]"
    property bool resume:true
    property string sessions:"{}"
    property string caps:"[60,60,60,60,60]"
    property int theme:0
    property int glass:90
    property bool large:false
    property bool taught:false
    property real greenSpeed:.010
    property real goldSpeed:.012
    property bool reduce:false
    property bool contrast:false
    property bool quiet:false
    property bool green:false
    property bool gold:false
    property string history:"[0,0,0,0,0,0,0,0,0,0]"
 }
 function toast(s){notice=s;hide.restart();if(player===0)prefs.alerts=JSON.stringify([s].concat(events).slice(0,6));else prefs.guestAlerts=JSON.stringify([s].concat(events).slice(0,6))}
 function selectPage(i){pauseGame();if(i===1&&!installed[sel])sel=0;page=i;row=0;choice=0;menu=false;if(i===3){refresh();gallery();item=0}}
 function act(i){
    if(i===0)menu=false
    if(i===1)selectPage(3)
    if(i===2)capture()
    if(i===3)swap()
    if(i===4)selectPage(0)
 }
 function play(){
    if(!installed[sel]){
       if(page!==2){selectPage(2);return}
       if(published.indexOf(sel)<0){toast("Currently unavailable");return}
       let add=function(j){if(j.id===3){prefs.green=true;prefs.greenSpeed=j.speed}else{prefs.gold=true;prefs.goldSpeed=j.speed}prefs.sync();toast(titles[j.id]+" added to your library")}
       let id=sel
       if(linked)api("install",{id:id},j=>add({id:id,speed:j.speed}))
       else add({id:id,speed:id===3?.010:.012})
       return
    }
    if(prefs.resume&&saved[slot]&&!lost){
       let a=saved[slot];pos=a[0];target=a[1];score=a[2];direction=a[3];playing=true;return
    }
    playing=true;score=0;lost=false;pos=0;direction=1;target=.5
 }
 function hit(){
   if(lost){play();return}
   if(Math.abs(pos-target)>gap*.5){lost=true;let v=JSON.parse(prefs.sessions);delete v[slot];prefs.sessions=JSON.stringify(v);return}
   score++
   if(score>best){
       let h=bests.slice();h[player*5+sel]=score;prefs.history=JSON.stringify(h)
   }
   if([1,5,10,20].indexOf(score)>=0&&!prefs.quiet)toast(trophy(score)+"   /   "+xp+" XP")
   target=target>.5?.18+Math.random()*.2:.62+Math.random()*.2
 }
 function key(k){
   if(intro){intro=false;return}
   if(modal!==""){modalKey(k);return}
   if(k==="record"){record();return}
   if(k==="replay"){replay();return}
   if(k==="capture"){capture();return}
   if(k==="menu"){menu=!menu;choice=0;return}
   if(k==="back"){if(menu)menu=false;else if(playing){pauseGame();lost=false}else selectPage(0);return}
   let dx=k==="left"?-1:k==="right"?1:0
   let dy=k==="up"?-1:k==="down"?1:0
   if(menu){
      choice=(choice+dy+5)%5
      if(k==="ok")act(choice)
      return
   }
   if(page===3){
      if(dx){tab=(tab+dx+5)%5;item=0}
      item=(item+dy+lists[tab].length)%lists[tab].length
      if(k==="ok")option(item)
      return
   }
   if(playing){if(k==="ok")hit();return}
   if(dy)row=dy<0?1:0
   if(row===1){
      if(dx){selectPage((page+dx+4)%4);row=1}
      if(k==="ok")row=0
   }else{
      sel=(sel+dx+5)%5
      if(page===1&&dx){while(!installed[sel])sel=(sel+dx+5)%5}
      if(k==="ok")play()
   }
 }
 Timer {interval: 1550;running:true; onTriggered:intro=false}
 Timer {id:hide; interval:2200;onTriggered:notice=""}
 Timer {interval:5000;running:true;repeat:true;onTriggered:clock=Qt.formatTime(new Date(),"hh:mm")}
 Timer {interval:Math.round(1000/fps);running:playing&&!lost&&!menu&&!modal;repeat:true
   onTriggered:{
      pos+=direction*(60/fps)*((sel===3?prefs.greenSpeed:sel===4?prefs.goldSpeed:.007+sel*.0012)+Math.min(score,18)*.0005)*(sel===3?1+.45*Math.sin(pos*8):1)
      if(pos>=1||pos<=0){pos=Math.max(0,Math.min(pos,1));direction*=-1}
   }
 }
 property var published: [0,1,2,3,4]
 property bool linked:false
 Component.onCompleted:refresh()
 Timer{interval:1600;running:modal==="login";repeat:true;onTriggered:refresh()}
 property bool pending:false
 Timer {interval:90;repeat:true;running:true
   onTriggered:{
     if(pending)return
     let req=new XMLHttpRequest()
     req.open("GET","http://127.0.0.1:47821/status")
     pending=true
     req.onreadystatechange=function(){
       if(req.readyState!==4)return
       pending=false
       if(req.status===200){
         let m=JSON.parse(req.responseText);statusText=m.cpu+" CPU    /    "+m.free+" MiB available"
         if(m.key)key(m.key)
       }else interval=3000
     }
     req.send()
   }
 }
 FontLoader{id:mainFont;source:"OpenSans-Regular.ttf"}
 FontLoader{id:boldFont;source:"OpenSans-Bold.ttf"}
 component Label: Text {color:"white"; font.family:mainFont.name; font.pixelSize:prefs.large?22:18; textFormat:Text.PlainText}
 component Tap: MouseArea {anchors.fill:parent;cursorShape:Qt.PointingHandCursor}
 Item {
  id:stage; anchors.centerIn:parent;width:1280;height:720;scale:Math.min(win.width/1280,win.height/720);clip:true;focus:true
  Keys.onPressed:event=>{
   const keys={};keys[Qt.Key_Return]="ok";keys[Qt.Key_Enter]="ok";keys[Qt.Key_Space]="ok";keys[Qt.Key_Escape]="back";keys[Qt.Key_Backspace]="back";keys[Qt.Key_Left]="left";keys[Qt.Key_Right]="right";keys[Qt.Key_Up]="up";keys[Qt.Key_Down]="down";keys[Qt.Key_Home]="menu";keys[Qt.Key_Tab]="menu";keys[Qt.Key_M]="menu"
   keys[Qt.Key_F8]="capture";keys[Qt.Key_F9]="record";keys[Qt.Key_F10]="replay"
   if(event.key>=Qt.Key_0&&event.key<=Qt.Key_9){key(String(event.key-Qt.Key_0));event.accepted=true;return}
   if(keys[event.key]){event.accepted=true;if(!event.isAutoRepeat)key(keys[event.key])}
  }
  Repeater {model:5
   Image {required property int index;anchors.fill:parent;source:index+".jpg";opacity:index===sel?1:0
     Behavior on opacity { NumberAnimation {duration:prefs.reduce?0:340} }
   }
  }
  Rectangle {anchors.fill:parent;gradient:Gradient{orientation:Gradient.Horizontal
    GradientStop{position:0;color:"#ed040914"} GradientStop{position:.68;color:"#00040914"}}}
  Rectangle {anchors.fill:parent;gradient:Gradient{
    GradientStop{position:0;color:"#99040914"} GradientStop{position:.34;color:"transparent"} GradientStop{position:1;color:"#ff040914"}}}
  Rectangle {anchors.fill:parent;color:"#68000000";visible:prefs.contrast}
  Image {visible:!playing;x:54;y:30;width:64;height:64;source:"mark.png"}
  Row {x:152;y:47;spacing:35;visible:!playing
    Repeater {model:pages
     Label {required property int index; required property string modelData; text:modelData;font.bold:page===index;color:page===index?"white":"#c5cedc"
      Rectangle{width:parent.width;height:row===1?5:2;y:34;color:accent;visible:page===index}
      Tap{onClicked:selectPage(index)}
     }
    }
  }
  Label{x:800;y:49;width:211;horizontalAlignment:Text.AlignRight;elide:Text.ElideRight;text:profileName;font.bold:true;Tap{onClicked:act(3)}}
  Rectangle{x:1025;y:58;width:8;height:8;radius:4;color:accent}
  Label{x:1066;y:49;text:clock}
  Rectangle{x:1157;y:39;width:58;height:44;radius:22;color:"#33ffffff"
    Label{anchors.centerIn:parent;text:"Menu";font.pixelSize:15}
    Tap{onClicked:key("menu")}
  }
  Item {anchors.fill:parent; visible:!playing&&page!==3&&page!==1
    Label{x:70;y:170;text:["KINETIX    /    ARCADE","LIBRARY    /    TIMING CHALLENGES",linked?"KINETIX STORE    /    CONNECTED":"KINETIX STORE    /    BUNDLED DEMOS"][page]||"";color:accent;font.bold:true;font.pixelSize:15;font.letterSpacing:2}
    Label{x:65;y:188;text:titles[sel];font.pixelSize:86;font.bold:true;font.letterSpacing:-4}
    Label{x:71;y:312;text:modes[sel]+"     /     Solo     /     Best  "+best;color:"#d3dfed";font.pixelSize:20}
    Rectangle{x:70;y:369;width:230;height:58;radius:29;color:accent
      Label{anchors.centerIn:parent;text:installed[sel]?(prefs.resume&&saved[slot]?"Resume":"Play challenge"):page===2?"Add to library":"View in store";font.bold:true;color:"#071121"}
      Tap{onClicked:play()}
    }
    Label{x:70;y:485;text:["Jump back in","All challenges","By KinetiX"][page]||"";font.bold:true;font.pixelSize:21}
    Row {x:70;y:528;spacing:16
      Repeater {model:5
        Item {required property int index;width:215;height:114
          Rectangle{anchors.fill:parent;anchors.margins:-5;radius:7;visible:index===sel;color:"transparent";border.color:accent;border.width:row===0?3:1}
          Image{anchors.fill:parent;source:index+".jpg"}
          Rectangle{anchors.fill:parent;gradient:Gradient{GradientStop{position:.32;color:"transparent"}GradientStop{position:1;color:"#f0050915"}}}
          Label{x:13;y:78;text:titles[index];font.bold:true;font.pixelSize:17}
          Label{x:12;y:9;text:installed[index]?"0"+(index+1):"+  STORE";font.pixelSize:12;font.bold:true}
          Tap{onClicked:{if(sel===index)play();else sel=index}}
        }
      }
    }
  }
  Item{anchors.fill:parent;visible:page===1&&!playing
    Label{x:68;y:129;text:"Library";font.bold:true;font.pixelSize:46}
    Label{x:72;y:213;text:"Installed     /     "+installed.filter(t=>t).length;font.bold:true}
    Row{x:70;y:253;spacing:16
      Repeater{model:5
        Item{required property int index;width:215;height:119;visible:installed[index]
          Rectangle{anchors.fill:parent;anchors.margins:-5;radius:8;border.color:accent;border.width:3;color:"transparent";visible:sel===index}
          Image{anchors.fill:parent;source:index+".jpg"}
          Rectangle{anchors.bottom:parent.bottom;width:parent.width;height:37;color:"#bd06101a";Label{x:12;y:6;text:titles[index];font.bold:true}}
          Tap{onClicked:{if(sel===index)play();else sel=index}}
        }
      }
    }
    Label{x:72;y:422;text:"Continue playing";font.bold:true}
    Label{x:72;y:482;text:"Suspend a challenge using Esc to add it here.";color:"#d9dfeb";visible:!prefs.resume||!titles.some((t,n)=>saved[player+"-"+n])}
    Row{x:70;y:469;spacing:16
     Repeater{model:5
      Rectangle{required property int index;width:215;height:130;radius:14;color:"#ce172738";visible:prefs.resume&&!!saved[player+"-"+index];border.color:index===sel?accent:"transparent"
       Label{x:17;y:22;text:titles[index];font.bold:true}
       Label{x:17;y:70;text:"Resume   /   Score "+(saved[player+"-"+index]||[0,0,0])[2];color:accent}
       Tap{onClicked:{sel=index;play()}}
      }
     }
    }
  }
  Item {anchors.fill:parent;visible:playing
    Rectangle{anchors.fill:parent;color:"#9a060b15"}
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:146;text:titles[sel]+"   /   "+modes[sel];color:accent;font.bold:true}
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:190;text:lost?"Run over":score;font.pixelSize:76;font.bold:true}
    Rectangle{x:190;y:348;width:900;height:38;radius:8;color:"#55ffffff"
      Rectangle{x:(target-gap*.5)*900;width:gap*900;height:38;color:accent}
      Rectangle{x:pos*900-4;y:-13;width:8;height:64;radius:4;color:"white"}
    }
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:445;text:lost?"Score  "+score+"     /     Best  "+best+"     /     Enter to retry":"Press Enter or click when the line reaches the colored zone."}
    Tap{anchors.topMargin:110;onClicked:hit()}
    Label{x:70;y:48;text:"Suspend";Tap{onClicked:key("back")}}
  }
  Label{x:70;y:672;color:"#bac9db";font.pixelSize:15;text:playing?"Esc   Suspend     /     M   Pause     /     F8   Capture     /     F9   "+(recording?"Save clip":"Record")+"     /     F10   Replay":"Up   Navigation      /      Left / Right   Browse      /      Enter   Select      /      Esc   Back      /      M   Quick menu"}
  Label{x:1065;y:672;text:"KINETIX   /   0.2";font.letterSpacing:2;font.pixelSize:14;color:"#b7c7de"}
  Rectangle{
    anchors.fill:parent;visible:page===3&&!menu;color:"#fb050c18"
    Tap{}
    Label{x:70;y:62;text:"Settings";font.pixelSize:44;font.bold:true}
    Label{x:70;y:143;text:profileName+"   /   "+sys.storage;color:accent}
    Label{x:1040;y:78;text:"Esc   /   Close";Tap{onClicked:selectPage(0)}}
    Column{x:68;y:207;spacing:12
      Repeater{model:categories
        Rectangle{required property int index;required property string modelData;width:275;height:64;radius:13;color:index===tab?accent:"#401d324d"
          Label{x:20;anchors.verticalCenter:parent.verticalCenter;text:modelData;color:index===tab?"#0b1524":"white";font.bold:true}
          Tap{onClicked:{tab=index;item=0}}
        }
      }
    }
    Column{x:380;y:190;spacing:10
      Repeater{model:lists[tab]
       Rectangle{required property int index;required property string modelData;width:820;height:61;radius:13;color:Qt.rgba(.1,.16,.24,prefs.glass/100);border.color:item===index?accent:"transparent";border.width:2
         Label{x:23;anchors.verticalCenter:parent.verticalCenter;text:modelData}
         Label{anchors.right:parent.right;anchors.rightMargin:25;anchors.verticalCenter:parent.verticalCenter;text:detail[tab][index];color:accent}
         Tap{onClicked:option(index)}
       }
      }
    }
    Label{x:70;y:665;text:"Left / Right   Category       Up / Down   Move       Enter   Select       Esc   Home";color:"#c7d4df"}
  }
  Rectangle {anchors.fill:parent;visible:menu;color:"#7202050b";Tap{onClicked:menu=false}}
  Rectangle {
   x:menu?842:1300;y:menu?0:113;width:438;height:menu?720:534;color:"#f2111c2c";radius:menu?0:24
   Behavior on x {NumberAnimation{duration:prefs.reduce?0:180;easing.type:Easing.OutCubic}}
   Tap{}
   Label{x:30;y:32;text:menu?"Quick menu":"Settings";font.bold:true;font.pixelSize:31}
   Label{x:375;y:31;text:"×";font.pixelSize:34;Tap{onClicked:key("back")}}
   Label{x:32;y:93;text:statusText;color:accent;font.pixelSize:16}
   Column{x:24;y:143;spacing:9
    Repeater {model:options
      Rectangle {required property int index;required property string modelData;width:390;height:58;radius:12;color:index===choice?"#344962":"#212f42";border.color:index===choice?accent:"transparent"
       Label{x:16;y:16;text:modelData}
       Label{anchors.right:parent.right;anchors.rightMargin:18;y:16;text:values[index];color:accent;font.bold:true}
       Tap{onClicked:{choice=index;act(index)}}
      }
    }
   }
   Label{x:32;y:485;text:"Up / Down   Move      /      Enter   Select      /      Esc   Close";font.pixelSize:15}
  }
  Rectangle{anchors.fill:parent;visible:modal!=="";color:modal==="login"?"#77040a15":"#ee050c17"
   Tap{}
   Rectangle{anchors.fill:parent;visible:modal==="login";color:"#050c17"
     Image{anchors.fill:parent;source:"0.jpg";opacity:.36}
     Image{x:55;y:38;source:"mark.png";width:74;height:74}
     Label{x:70;y:196;text:"KINETIX    /    FEDORA ATOMIC";font.letterSpacing:3;color:accent;font.pixelSize:15;font.bold:true}
     Label{x:64;y:221;text:"Who’s playing?";font.pixelSize:62;font.bold:true}
     Row{x:70;y:356;spacing:22
       Repeater{model:2
         Rectangle{required property int index;width:278;height:148;radius:19;color:picked===index?"#eb243950":"#cf111e33";border.width:2;border.color:picked===index?accent:"transparent"
          Rectangle{x:20;y:26;width:50;height:50;radius:25;color:index?"#d7b6ff":accent
            Label{anchors.centerIn:parent;text:index?"G":sys.name.slice(0,1).toUpperCase();font.bold:true;color:"#101928";font.pixelSize:24}}
          Label{x:20;y:95;text:index?"Guest":sys.name;font.bold:true;font.pixelSize:21}
          Tap{onClicked:{picked=index;signin(index?"guest":entry)}}
         }
       }
     }
     Label{x:72;y:545;text:!ready?"Starting local profiles...":picked?"Guest profile   /   No PIN":sys.locked?"Enter your device PIN":"Set up a six-digit device PIN";color:accent}
     Label{x:72;y:650;text:"Left / Right    Choose      Enter    Continue";font.pixelSize:16}
     Label{x:920;y:650;text:sys.storage+"   /   "+sys.free+" MiB free";font.pixelSize:16}
   }
   Item{visible:["pair","unlock","enroll"].indexOf(modal)>=0;anchors.fill:parent
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:70;text:modal==="pair"?"Enter your website code":modal==="enroll"?"Create a device PIN":"Welcome, "+sys.name;font.bold:true;font.pixelSize:40}
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:145;text:modal==="pair"?"On the local portal, select Link console.":"Use six digits. This is a local profile lock.";color:accent}
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:192;text:"* ".repeat(pin.length)+"_ ".repeat(6-pin.length);font.pixelSize:32}
    Grid{x:439;y:270;columns:3;spacing:12
     Repeater{model:12
       Rectangle{required property int index;width:126;height:66;radius:15;color:index===number?accent:"#26364b"
        Label{anchors.centerIn:parent;text:index===10?"Delete":index===11?"Cancel":(index+1)%10;color:index===number?"#081827":"white";font.bold:true}
        Tap{onClicked:digit(index)}
       }
     }
    }
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:615;text:busy?"Checking...":"Enter digits or use the keypad    /    Esc to go back"}
   }
   Item{visible:modal==="info"||modal==="confirm";anchors.fill:parent
     Label{x:110;y:138;text:modal==="info"?titleText:ask+"?";font.pixelSize:44;font.bold:true}
     Label{x:112;y:246;width:1060;wrapMode:Text.Wrap;lineHeight:1.35;text:modal==="info"?bodyText:"Press Enter to confirm or Esc to cancel.";font.pixelSize:23;color:"#ccdeed"}
     Label{x:112;y:585;text:modal==="info"?"Close":"Confirm";color:accent;font.bold:true;Tap{onClicked:key("ok")}}
     Label{x:350;y:585;text:"Cancel";visible:modal==="confirm";Tap{onClicked:key("back")}}
   }
   Item{visible:modal==="replay";anchors.fill:parent
     Image{anchors.centerIn:parent;width:972;height:547;cache:false;source:modal==="replay"?StandardPaths.writableLocation(StandardPaths.HomeLocation)+"/frame-"+player+"-"+frames[playhead]+".jpg":""}
     Label{x:156;y:37;text:"Replay   /   Frame "+(playhead+1)+"     Trim range   "+(startAt+1)+" - "+(endAt+1)}
     Label{x:156;y:657;text:"Left / Right   Seek      Up / Down   In / Out      Enter   Pause      F9   Save trim      Esc   Exit";font.pixelSize:17}
   }
   Item{visible:modal==="gallery";anchors.fill:parent
     Image{anchors.centerIn:parent;width:1040;height:585;source:modal==="gallery"&&shots[photo]?StandardPaths.writableLocation(StandardPaths.HomeLocation)+"/"+shots[photo]:""}
     Label{x:120;y:662;text:"Left / Right    Browse     "+(photo+1)+" / "+shots.length+"         Esc   Close";Tap{onClicked:key("back")}}
   }
  }
  Rectangle {visible:notice!=="";width:630;height:56;radius:16;color:"#f01e3047";anchors.horizontalCenter:parent.horizontalCenter;y:96
    Label{anchors.centerIn:parent;text:notice;color:accent}}
  Rectangle {anchors.fill:parent;color:"#050810";opacity:intro?1:0;visible:opacity>0
    Behavior on opacity{NumberAnimation{duration:prefs.reduce?0:450}}
    Repeater{model:prefs.reduce?0:54
     Rectangle{required property int index;property real radiusFactor:1;property real theta:index*2.39996
       width:index%3+2;height:width;radius:width/2;color:index%2?accent:"white";x:640+Math.cos(theta)*radiusFactor*(100+index*9);y:360+Math.sin(theta)*radiusFactor*(100+index*6)
       NumberAnimation on radiusFactor{from:1;to:0;duration:800+index*12;easing.type:Easing.InCubic}
     }}
    Image{anchors.centerIn:parent;source:"mark.png";width:145;height:145;NumberAnimation on scale{from:prefs.reduce?1:.6;to:1;duration:1200;easing.type:Easing.OutCubic}}
    Tap{onClicked:intro=false}
  }
 }
}
