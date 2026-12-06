package body Grid is

   type Terrain_Map is array (Row_Index, Column_Index) of Tile;
   Terrain : constant Terrain_Map := 
      (1 => (3 => Rock, others => Ground),
       2 => (2 => Food, others => Ground),
       others => ( others => Ground));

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
   
end Grid;