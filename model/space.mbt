///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct SpaceOpening {
  offset : Int32
  viaPortal : String
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct SpaceOpenings {
  top : SpaceOpening?
  right : SpaceOpening?
  bottom : SpaceOpening?
  left : SpaceOpening?
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) enum SpaceSide {
  TopSide
  RightSide
  BottomSide
  LeftSide
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct LocatedPosition {
  space : Int32
  pos : Position
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub(all) struct Space {
  width : Int32
  height : Int32
  openings : SpaceOpenings
  boxes : Array[Box]
  targets : Array[Target]
}

///|
pub fn opening(offset : Int32, via_portal : String) -> SpaceOpening {
  { offset, viaPortal: via_portal, }
}
