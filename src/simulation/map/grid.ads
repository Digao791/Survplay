with Game_Config;

package Grid is

   --[Map size: 25 Tiles]
   --[5 x 5 Grid]
   subtype Row_Index is Positive range 1 .. Game_Config.Grid_Rows;
   subtype Column_Index is Positive range 1 .. Game_Config.Grid_Columns;

   type Position is record
      Row      :  Row_Index;
      Column   :  Column_Index;
   end record;

   type Tile is (Ground, Rock, Food);
   type Direction is (North, South, West, East);

   Start_Position : constant Position := 
      (Row => Game_Config.Start_Row, Column => Game_Config.Start_Column);
   function Tile_At (Position_At : Position) return Tile;   
      -- Builds the map from a fixed layout (Game_Config.Layout, or one in a test)
   procedure Load (Layout : Game_Config.Layout_Rows);

   -- Builds the map from a seed: Rock_Count rocks and Food_Count food
   -- on random tiles, never on the start or its neighbours
   procedure Generate (Seed : Natural);

      -- One row as text (". # F"), the same format as the Layout
   function Row_Image (Row : Row_Index) return String;

      -- The food bushes, numbered in reading order (row by row, left to right)
   subtype Bush_Index is Positive range 1 .. Game_Config.Max_Bushes;

   function Get_Bushes_Count return Natural;
   function Bush_At (Index : Bush_Index) return Position;

   -- The number of the bush on that tile, or 0 when the tile has no bush
   function Bush_Of (Position_At : Position) return Natural;

   function Move(From : Position ; Toward : Direction) return Position;

end Grid;