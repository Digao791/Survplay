package body Grid is

   type Terrain_Map is array (Row_Index, Column_Index) of Tile;

   function Build_Terrain return Terrain_Map
   is
      Map: Terrain_Map := (others => (others => Ground)); 
   begin
      for Row in Row_Index loop
         for Column in Column_Index loop
            case Game_Config.Layout (Row)(Column) is
               when '.' => Map(Row, Column) := Ground;
               when '#' => Map(Row, Column) := Rock;
               when 'F' => Map(Row, Column) := Food;
               when others =>
                  raise Program_Error with
                     "Game_Config.Layout: Unknown tile "
                     & Game_Config.Layout (Row) (Column) & "' at row"
                     & Row_Index'Image (Row) & ", column"
                     & Column_Index'Image (Column);
            end case;
         end loop;
      end loop;
      return Map;
   end Build_Terrain;

   Terrain : constant Terrain_Map := Build_Terrain;

   function Tile_At (Position_At : Position) return Tile is
      (Terrain (Position_At.Row, Position_At.Column));

   function Move(From : Position; Toward : Direction) return Position 
   is
      Next_Row : Integer := From.Row;
      Next_Column : Integer := From.Column;
   begin
      case Toward is
         when North => Next_Row := Next_Row - 1;
         when South => Next_Row := Next_Row + 1;
         when West  => Next_Column := Next_Column - 1;
         when East  => Next_Column := Next_Column + 1;   
      end case;

      if Next_Row not in Row_Index or else Next_Column not in Column_Index then
         return From;
      end if;
      
      declare
         Destination : constant Position := 
            (Row => Next_Row, Column => Next_Column);
      begin
         if Tile_At (Destination) = Rock then
            return from;
         end if;

         return Destination;
      end;
   end Move;
   
begin

   if Terrain (Start_Position.Row, Start_Position.Column) = Rock then
      raise Program_Error with "Game_Config: the start position is on a rock";
   end if;
   
end Grid;