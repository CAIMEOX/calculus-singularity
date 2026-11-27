///|
fn tile_role(kind : EntityKind) -> String {
  match kind {
    Wall => "wall"
    Term(Atom(_)) => "atom"
    Term(Implication(_, _)) => "implication"
    Term(And(_, _)) => "and"
    Term(Or(_, _)) => "or"
    Term(Neg(_)) => "neg"
    Token(Pi1) => "pi1"
    Token(Pi2) => "pi2"
    SpaceBox(_) => "space"
  }
}

///|
fn tile_texture_view(
  kind : EntityKind,
  dark : Bool,
  parameter~ : Bool = false,
) -> @html.Html {
  @html.img(
    src=tile_texture_url(tile_role(kind), entity_symbol(kind), dark, parameter),
    alt="",
    class=if parameter {
      "board-tile-texture board-tile-texture--parameter"
    } else {
      "board-tile-texture"
    },
  )
}

///|
fn player_texture_view(dark : Bool) -> @html.Html {
  @html.img(
    src=tile_texture_url("player", "λ", dark, false),
    alt="λ",
    class="board-tile-texture",
  )
}

///|
#cfg(target="js")
extern "js" fn tile_texture_url(
  role : String,
  symbol : String,
  dark : Bool,
  parameter : Bool,
) -> String =
  #| (() => {
  #|   const textures = new Map();
  #|   const strokes = {
  #|     implication: [[[29, 47], [67, 47]], [[53, 34], [67, 47], [53, 60]]],
  #|     and: [[[32, 60], [48, 34], [64, 60]]],
  #|     or: [[[32, 34], [48, 60], [64, 34]]],
  #|     neg: [[[32, 41], [63, 41], [63, 57]]],
  #|   };
  #|   return (role, symbol, dark, parameter) => {
  #|     const theme = dark ? "dark" : "light";
  #|     const key = `${theme}:${role}:${symbol}:${parameter}`;
  #|     if (textures.has(key)) return textures.get(key);
  #|     const style = getComputedStyle(document.documentElement);
  #|     const color = part => style.getPropertyValue(`--tile-${role}-${theme}-${part}`).trim();
  #|     const fill = color("fill");
  #|     const rim = color("rim");
  #|     const ink = color("ink");
  #|     const canvas = document.createElement("canvas");
  #|     canvas.width = canvas.height = 192;
  #|     const ctx = canvas.getContext("2d");
  #|     ctx.scale(2, 2);
  #|     ctx.fillStyle = fill;
  #|     ctx.fillRect(0, 0, 96, 96);
  #|     ctx.lineWidth = 2;
  #|     ctx.strokeStyle = rim;
  #|     ctx.strokeRect(1, 1, 94, 94);
  #|     ctx.fillStyle = ctx.strokeStyle = ink;
  #|     if (strokes[role]) {
  #|       ctx.lineJoin = "miter";
  #|       ctx.lineWidth = 3.5;
  #|       for (const [first, ...rest] of strokes[role]) {
  #|         ctx.beginPath();
  #|         ctx.moveTo(first[0], first[1]);
  #|         for (const [x, y] of rest) ctx.lineTo(x, y);
  #|         ctx.stroke();
  #|       }
  #|     } else {
  #|       const token = role === "pi1" || role === "pi2";
  #|       ctx.textAlign = "center";
  #|       ctx.textBaseline = "middle";
  #|       ctx.font = `400 ${token ? 37 : 46}px Georgia, 'Times New Roman', serif`;
  #|       ctx.fillText(symbol, 48, 48, 68);
  #|     }
  #|     if (parameter) {
  #|       ctx.fillStyle = ink;
  #|       ctx.fillRect(68, 8, 20, 20);
  #|       ctx.fillStyle = fill;
  #|       ctx.textAlign = "center";
  #|       ctx.textBaseline = "middle";
  #|       ctx.font = "400 19px Georgia, 'Times New Roman', serif";
  #|       ctx.fillText("x", 78, 17);
  #|     }
  #|     const url = canvas.toDataURL();
  #|     if (textures.size >= 128) textures.delete(textures.keys().next().value);
  #|     textures.set(key, url);
  #|     return url;
  #|   };
  #| })()

///|
fn distant_room_view(room : Space, dark : Bool) -> @html.Html {
  let cells = FixedArray::make(room.width * room.height, "floor")
  for target in room.targets {
    cells[board_cell_index(room.width, target.position)] = "goal"
  }
  for box in room.boxes {
    cells[board_cell_index(room.width, box.position)] = tile_role(box.kind)
  }
  @html.img(
    src=distant_room_url(room.width, room.height, cells, dark),
    alt="",
    class="play-room-distant",
  )
}

///|
#cfg(target="js")
extern "js" fn distant_room_url(
  width : Int32,
  height : Int32,
  cells : FixedArray[String],
  dark : Bool,
) -> String =
  #| (() => {
  #|   const plans = new Map();
  #|   return (width, height, cells, dark) => {
  #|     const theme = dark ? "dark" : "light";
  #|     const key = `${theme}:${width}:${height}:${cells.join(",")}`;
  #|     if (plans.has(key)) return plans.get(key);
  #|     const style = getComputedStyle(document.documentElement);
  #|     const color = name => style.getPropertyValue(`--${name}`).trim();
  #|     const wall = color(`room-wall-${theme}`);
  #|     const floor = color(`room-floor-${theme}`);
  #|     const canvas = document.createElement("canvas");
  #|     const cell = 8;
  #|     canvas.width = width * cell;
  #|     canvas.height = height * cell;
  #|     const ctx = canvas.getContext("2d");
  #|     ctx.fillStyle = floor;
  #|     ctx.fillRect(0, 0, canvas.width, canvas.height);
  #|     for (let i = 0; i < cells.length; i++) {
  #|       const role = cells[i];
  #|       if (role === "floor") continue;
  #|       const x = (i % width) * cell;
  #|       const y = Math.floor(i / width) * cell;
  #|       if (role === "wall") {
  #|         ctx.fillStyle = wall;
  #|         ctx.fillRect(x, y, cell, cell);
  #|       } else if (role === "goal") {
  #|         ctx.strokeStyle = wall;
  #|         ctx.strokeRect(x + 1.5, y + 1.5, cell - 3, cell - 3);
  #|       } else {
  #|         ctx.fillStyle = color(`tile-${role}-${theme}-fill`);
  #|         ctx.fillRect(x + 1, y + 1, cell - 2, cell - 2);
  #|       }
  #|     }
  #|     const url = canvas.toDataURL();
  #|     if (plans.size >= 96) plans.delete(plans.keys().next().value);
  #|     plans.set(key, url);
  #|     return url;
  #|   };
  #| })()
