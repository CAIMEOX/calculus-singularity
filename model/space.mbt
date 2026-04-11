///|
pub(all) struct SpaceOpening {
  offset : Int
  viaPortal : String
} derive(Eq, ToJson, @json.FromJson)

///|
pub(all) struct SpaceOpenings {
  top : SpaceOpening?
  right : SpaceOpening?
  bottom : SpaceOpening?
  left : SpaceOpening?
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

///|
pub fn opening(offset : Int, via_portal : String) -> SpaceOpening {
  { offset, viaPortal: via_portal }
}
