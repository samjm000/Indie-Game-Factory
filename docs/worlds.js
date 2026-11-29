"use strict";

const WIDTH = 1000;
const HEIGHT = 600;

function polygon(ctx, fill, points) {
  ctx.fillStyle = fill;
  ctx.beginPath();
  ctx.moveTo(...points[0]);
  for (const point of points.slice(1)) ctx.lineTo(...point);
  ctx.closePath();
  ctx.fill();
}

function oval(ctx, fill, x, y, rx, ry = rx) {
  ctx.fillStyle = fill;
  ctx.beginPath();
  ctx.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2);
  ctx.fill();
}

function gradient(ctx, ...colors) {
  const fill = ctx.createLinearGradient(0, 0, 0, HEIGHT);
  colors.forEach((color, index) => fill.addColorStop(index / (colors.length - 1), color));
  return fill;
}

function randomFrom(seed) {
  return () => {
    seed = (Math.imul(1664525, seed) + 1013904223) >>> 0;
    return seed / 4294967296;
  };
}

function fir(ctx, x, y, size, color) {
  polygon(ctx, color, [[x, y-size], [x+size*.17,y-size*.66], [x+size*.10,y-size*.68],
    [x+size*.26,y-size*.43], [x+size*.17,y-size*.45], [x+size*.34,y-size*.14],
    [x+size*.05,y-size*.18], [x+size*.045,y], [x-size*.045,y],
    [x-size*.045,y-size*.18], [x-size*.34,y-size*.14], [x-size*.17,y-size*.45],
    [x-size*.26,y-size*.43], [x-size*.1,y-size*.68], [x-size*.17,y-size*.66]]);
}

function tower(ctx, x, base, width, height, wall, roof) {
  const y = base - height;
  ctx.fillStyle = wall;
  ctx.fillRect(x, y, width, height);
  polygon(ctx, roof, [[x-5,y+2], [x+width*.52,y-width*1.1], [x+width+5,y+2]]);
  polygon(ctx, "#0e1529", [[x+width*.44,y+12], [x+width*.56,y+12], [x+width*.56,y+26], [x+width*.44,y+26]]);
  ctx.fillStyle = "#f39d6f";
  ctx.fillRect(x+width*.48, y+14, width*.07, 10);
  ctx.fillRect(x+width*.43, y-width*1.1-12, 2, 12);
}

function drawNight(ctx) {
  const random = randomFrom(36);
  ctx.fillStyle = gradient(ctx, "#201938", "#613759", "#aa526d", "#352945");
  ctx.fillRect(0, 0, WIDTH, HEIGHT);
  for (let i = 0; i < 125; i++) {
    const x = random()*WIDTH;
    const y = random()*365;
    oval(ctx, i % 5 ? "#ffd8d859" : "#ffd9bba8", x, y, .5+random()*1.4);
  }
  const halo = ctx.createRadialGradient(323,180,44,323,180,172);
  halo.addColorStop(0, "#ffc49d7d");
  halo.addColorStop(1, "#ffc49d00");
  oval(ctx, halo, 323, 180, 172);
  oval(ctx, "#ffd3a7", 323, 180, 92);
  for (let i = 0; i < 25; i++) {
    const angle = random()*Math.PI*2;
    const radius = random()*71;
    oval(ctx, "#b964793b", 323+radius*Math.cos(angle), 180+radius*Math.sin(angle), 3+random()*13, 1+random()*5);
  }
  polygon(ctx, "#604064", [[0,360],[142,269],[253,356],[421,245],[551,334],[695,259],[814,306],[937,240],[1000,298],[1000,600],[0,600]]);
  polygon(ctx, "#452f52", [[0,395],[116,334],[214,405],[407,316],[533,389],[651,343],[770,401],[913,332],[1000,374],[1000,600],[0,600]]);
  polygon(ctx, "#302640", [[0,450],[113,424],[241,399],[371,410],[522,458],[665,413],[830,366],[1000,402],[1000,600],[0,600]]);
  polygon(ctx, "#1d1d32", [[150,448],[188,373],[225,352],[347,364],[412,424],[505,487],[0,541]]);
  tower(ctx, 194, 412, 46, 101, "#1c1c31", "#1c1c31");
  tower(ctx, 334, 413, 39, 120, "#1c1c31", "#1c1c31");
  ctx.fillStyle = "#18192e";
  ctx.fillRect(234, 334, 106, 76);
  for (let x = 237; x < 342; x += 15) ctx.fillRect(x, 326, 8, 11);
  tower(ctx, 263, 385, 49, 158, "#18192e", "#18192e");
  tower(ctx, 370, 431, 31, 93, "#191a2e", "#191a2e");
  for (let i = 0; i < 7; i++) {
    const x = 366 + i*25+random()*18;
    const y = 168 + random()*64;
    polygon(ctx, "#211b32", [[x-12,y-4],[x-5,y-5],[x,y],[x+7,y-7],[x+13,y-7],[x+8,y-3],[x+6,y+3],[x,y+5],[x-5,y+1]]);
  }
  polygon(ctx, "#18192e", [[0,481],[84,453],[202,483],[332,520],[548,497],[757,476],[899,425],[1000,453],[1000,600],[0,600]]);
  polygon(ctx, "#50354a", [[120,600],[299,572],[364,540],[293,509],[278,482],[293,465],[313,489],[404,538],[376,570],[281,600]]);
  for (let i = 0; i < 44; i++) {
    const x = random()*WIDTH;
    const y = 512+random()*87;
    fir(ctx, x, y, 24+random()*116, i % 4 ? "#17172b" : "#232039");
  }
  polygon(ctx, "#131526", [[0,567],[118,556],[214,600],[0,600]]);
  polygon(ctx, "#131526", [[1000,548],[915,548],[844,577],[793,600],[1000,600]]);
}

function lighthouse(ctx, x, y) {
  polygon(ctx, "#fff0c5", [[x-23,y],[x-13,y-113],[x+12,y-113],[x+25,y]]);
  polygon(ctx, "#d34e63", [[x-19,y-34],[x-16,y-61],[x+18,y-61],[x+21,y-34]]);
  polygon(ctx, "#d34e63", [[x-14,y-85],[x-12,y-110],[x+13,y-110],[x+16,y-85]]);
  ctx.fillStyle = "#2a5860";
  ctx.fillRect(x-21,y-126,42,24);
  ctx.fillStyle = "#ffe7a1";
  ctx.fillRect(x-15,y-123,11,16);
  ctx.fillRect(x+3,y-123,12,16);
  polygon(ctx, "#a93e60", [[x-27,y-126],[x,y-151],[x+27,y-126]]);
}

function drawDay(ctx) {
  const random = randomFrom(73);
  ctx.fillStyle = gradient(ctx, "#5c99ab", "#9bd0bc", "#ffc18e", "#e2a988");
  ctx.fillRect(0, 0, WIDTH, HEIGHT);
  const halo = ctx.createRadialGradient(669,157,34,669,157,146);
  halo.addColorStop(0, "#fff4bc9d");
  halo.addColorStop(1, "#fff4bc00");
  oval(ctx, halo, 669, 157, 146);
  oval(ctx, "#fff2b4", 669, 157, 68);
  for (let i = 0; i < 12; i++) {
    const x = random()*WIDTH;
    const y = 45+random()*218;
    oval(ctx, "#ffe5c478", x, y, 26+random()*53, 3+random()*8);
    oval(ctx, "#fff4d459", x+27, y-3, 24+random()*45, 5+random()*7);
  }
  polygon(ctx, "#8aa6a4", [[0,320],[90,299],[172,264],[271,306],[348,322],[462,291],[529,315],[728,290],[812,284],[1000,328],[1000,600],[0,600]]);
  ctx.fillStyle = gradient(ctx, "#b7dece", "#68aebb", "#337f92", "#17627b");
  ctx.fillRect(0, 336, WIDTH, HEIGHT-336);
  for (let i = 0; i < 110; i++) {
    const x = random()*WIDTH;
    const y = 346+random()*250;
    oval(ctx, i%5 ? "#eaffd734" : "#f7e8b76d", x, y, 4+random()*30, .5+random()*1.3);
  }
  polygon(ctx, "#427e7c", [[301,436],[417,408],[478,352],[532,332],[584,353],[654,303],[744,318],[809,365],[876,374],[944,435],[867,466],[572,468],[408,454]]);
  polygon(ctx, "#416b66", [[301,436],[449,421],[549,399],[655,352],[749,351],[811,389],[899,401],[944,435],[867,466],[572,468],[408,454]]);
  polygon(ctx, "#7bb77b", [[301,436],[417,408],[478,352],[532,332],[584,353],[654,303],[744,318],[809,365],[876,374],[899,401],[811,389],[749,351],[655,352],[549,399],[449,421]]);
  polygon(ctx, "#d5d099", [[575,390],[631,372],[673,346],[700,322],[707,324],[685,353],[636,382],[602,393],[581,403],[543,411],[534,407]]);
  lighthouse(ctx, 709, 328);
  for (let i = 0; i < 21; i++) {
    const x = 479+random()*358;
    const y = 390+12*Math.sin(x/56)+random()*20;
    fir(ctx, x, y, 13+random()*23, i%2 ? "#356d62" : "#4d866a");
  }
  for (let i = 0; i < 5; i++) {
    const x = 513+i*17;
    const y = 386-i*3+(i%2)*7;
    ctx.fillStyle = i%2 ? "#f9d7a4" : "#ffedba";
    ctx.fillRect(x, y-14, 18, 14);
    polygon(ctx, i%2 ? "#9d485c" : "#cb655f", [[x-3,y-13],[x+9,y-23],[x+21,y-13]]);
  }
  for (let i = 0; i < 4; i++) {
    const x = 562+i*23;
    const y = 202+i*6-(i%2)*12;
    polygon(ctx, "#174d647c", [[x-7,y-3],[x-3,y-4],[x,y],[x+5,y-5],[x+10,y-7],[x+5,y-2],[x,y+2],[x-3,y]]);
  }
  polygon(ctx, "#306d66", [[1000,486],[917,490],[841,528],[745,534],[633,591],[560,600],[1000,600]]);
  polygon(ctx, "#3d9271", [[1000,486],[917,490],[841,528],[745,534],[633,591],[708,572],[803,567],[898,535],[1000,527]]);
  for (let i = 0; i < 56; i++) {
    const x = 700+random()*300;
    const y = 592-(x-700)*.20+random()*38;
    const color = ["#fcad8b","#ffe6a0","#ace6a0"][i%3];
    oval(ctx, color, x, y, 1+random()*3);
  }
}

const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
const scenes = [...document.querySelectorAll("[data-scene]")].map(element => {
  const canvas = element.querySelector("canvas");
  const picture = document.createElement("canvas");
  picture.width = WIDTH;
  picture.height = HEIGHT;
  const scene = canvas.dataset.world;
  (scene === "night" ? drawNight : drawDay)(picture.getContext("2d"));
  return { element, canvas, picture, scene, hero: canvas.dataset.view === "hero" };
});

let waiting = false;

function paint() {
  waiting = false;
  const density = Math.min(window.devicePixelRatio || 1, 2);
  for (const { element, canvas, picture, scene, hero } of scenes) {
    const { width, height, top, bottom } = element.getBoundingClientRect();
    if (!width || !height || bottom < 0 || top > window.innerHeight) continue;
    const pixelWidth = Math.round(width*density);
    const pixelHeight = Math.round(height*density);
    if (canvas.width !== pixelWidth) canvas.width = pixelWidth;
    if (canvas.height !== pixelHeight) canvas.height = pixelHeight;
    const drift = reducedMotion.matches ? 0 : Math.max(-24, Math.min(24, (top - 100)*.065));
    const scale = Math.max(pixelWidth/WIDTH, (pixelHeight + 48*density)/HEIGHT);
    const mask = hero ? (scene === "night" ? .30 : .71) : .5;
    const ctx = canvas.getContext("2d");
    ctx.drawImage(picture, (pixelWidth-WIDTH*scale)*mask,
      (pixelHeight-HEIGHT*scale)/2 + drift*density, WIDTH*scale, HEIGHT*scale);
  }
}

function queuePaint() {
  if (waiting) return;
  waiting = true;
  requestAnimationFrame(paint);
}

window.addEventListener("scroll", queuePaint, { passive: true });
window.addEventListener("resize", queuePaint);
reducedMotion.addEventListener("change", queuePaint);
queuePaint();
