///|
pub(all) struct SpaceOpenings {
  top : Int?
  right : Int?
  bottom : Int?
  left : Int?
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) enum SpaceSide {
  TopSide
  RightSide
  BottomSide
  LeftSide
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) struct LocatedPosition {
  space : Int
  pos : Position
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) struct Space {
  width : Int
  height : Int
  openings : SpaceOpenings
  boxes : Array[Box]
  targets : Array[Target]
} derive(Eq, ToJson, @json.FromJson)
