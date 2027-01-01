import {basicSetup,EditorView} from "codemirror";
import {EditorState,Compartment} from "@codemirror/state";
import {keymap} from "@codemirror/view";
import {indentWithTab,undo,redo} from "@codemirror/commands";
import {openSearchPanel} from "@codemirror/search";
import {LanguageDescription} from "@codemirror/language";
import {languages} from "@codemirror/language-data";
import {oneDark} from "@codemirror/theme-one-dark";
const lang=new Compartment(),look=new Compartment(),wrap=new Compartment();
let view,path=null,timer=null,opt={theme:"dark",size:14,wrap:false};
const states=new Map();
const theme=()=>[opt.theme==="light"?[]:oneDark,EditorView.theme({
 "&":{height:"100%",fontSize:opt.size+"px"},
 ...(opt.theme==="amoled"?{"&,.cm-gutters":{backgroundColor:"#000 !important"}}:{})})];
const conf=()=>[look.reconfigure(theme()),wrap.reconfigure(opt.wrap?EditorView.lineWrapping:[])];
function flush(){if(timer){clearTimeout(timer);timer=null;
 F.postMessage(JSON.stringify({path,text:view.state.doc.toString()}));}}
function create(doc){return EditorState.create({doc,extensions:[basicSetup,keymap.of([indentWithTab]),
 lang.of([]),look.of(theme()),wrap.of(opt.wrap?EditorView.lineWrapping:[]),
 EditorView.updateListener.of(u=>{if(u.docChanged){clearTimeout(timer);timer=setTimeout(flush,600);}})]});}
window.openDoc=async(p,text)=>{
 flush(); if(view&&path)states.set(path,view.state);
 path=p; const s=states.get(p)||create(text);
 if(view)view.setState(s);else view=new EditorView({state:s,parent:document.body});
 view.dispatch({effects:conf()});
 const pawn=/\.(pwn|inc)$/i.test(p);
 const d=LanguageDescription.matchFilename(languages,pawn?"a.c":p.split("/").pop());
 if(d){const l=await d.load();if(path===p)view.dispatch({effects:lang.reconfigure(l)});}
};
window.closeDoc=p=>{if(p===path){flush();path=null;}states.delete(p);};
window.setOpt=o=>{opt=o;if(view)view.dispatch({effects:conf()});};
window.cmd=c=>{if(!view)return;({undo,redo,find:openSearchPanel})[c](view);};
window.flush=flush;
