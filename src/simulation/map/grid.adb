package body Grid is

   type Terrain_Map is array (Row_Index, Column_Index) of Tile;

   Terrain : Terrain_Map := (others => (others => Ground));

   procedure Load (Layout : Game_Config.Layout_Rows) is
   begin
      for Row in Row_Index loop
         for Column in Column_Index loop
            case Layout (Row)(Column) is
               when '.' => Terrain (Row, Column) := Ground;
               when '#' => Terrain (Row, Column) := Rock;
               when 'F' => Terrain (Row, Column) := Food;
               when others =>
                  raise Program_Error with
                     "Layout: Unknown tile '"
                     & Layout (Row) (Column) & "' at row"
                     & Row_Index'Image (Row) & ", column"
                     & Column_Index'Image (Column);
            end case;
         end loop;
      end loop;

      if Terrain (Start_Position.Row, Start_Position.Column) = Rock then
         raise Program_Error with "Layout: the start position is on a rock";
      end if;
   end Load;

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

   Load (Game_Config.Layout);

end Grid;