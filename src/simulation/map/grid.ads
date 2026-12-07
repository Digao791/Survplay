package Grid is

   --[Map size: 25 Tiles]
   --[5 x 5 Grid]
   subtype Row_Index is Positive range 1 .. 5;
   subtype Column_Index is Positive range 1 .. 5;

   type Position is record
      Row      :  Row_Index;
      Column   :  Column_Index;
   end record;

   type Tile is (Ground, Rock, Food);
   type Direction is (North, South, West, East);

   Start_Position : constant Position := (Row => 1, Column => 1);
   function Tile_At (Position_At : Position) return Tile;

   function Move(From : Position ; Toward : Direction) return Position;

end Grid;