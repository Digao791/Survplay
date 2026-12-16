with Map_Random;

package body Grid is

   type Terrain_Map is array (Row_Index, Column_Index) of Tile;

   Terrain : Terrain_Map := (others => (others => Ground));
   Symbol : constant array (Tile) of Character :=
      (Ground => '.', Rock => '#', Food => 'F');

   Bushes : array (Bush_Index) of Position := (others => Start_Position);
   Bushes_Count : Natural := 0;

   -- Numbers the food tiles in reading order and checks there are
   -- exactly Food_Count of them (the game and the Q-table rely on it)
   procedure Index_Bushes is
      Found : Natural := 0;
   begin
      for Row in Row_Index loop
         for Column in Column_Index loop
            if Terrain (Row, Column) = Food then
               Found := Found + 1;
               Bushes_Count := Found;
               if Found <= Game_Config.Max_Bushes then
                  Bushes (Found) := (Row => Row, Column => Column);
               end if;
            end if;
         end loop;
      end loop;

      if Found > Game_Config.Max_Bushes then
         raise Program_Error with
            "Map: found" & Natural'Image (Found) & " food tiles, but Food_Count is"
            & Natural'Image (Game_Config.Max_Bushes);
      end if;
   end Index_Bushes;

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

      Index_Bushes;

   end Load;

   function Get_Bushes_Count return Natural is 
      (Bushes_Count);

   function Tile_At (Position_At : Position) return Tile is
      (Terrain (Position_At.Row, Position_At.Column));

   procedure Generate (Seed : Natural) is
      Gen : Map_Random.Generator;

      -- The start and its 4 neighbours (distance 1, no diagonals)
      function Is_Reserved (Row : Row_Index; Column : Column_Index) return Boolean is
         (abs (Row - Start_Position.Row)
            + abs (Column - Start_Position.Column) <= 1);

      -- Draws random tiles until Count of them got the Tile.
      -- A drawn tile that is reserved or already taken is drawn again.
      procedure Place (What : Tile; Count : Natural) is
         Placed : Natural := 0;
      begin
         while Placed < Count loop
            declare
               Row    : constant Row_Index :=
                  Map_Random.Between (Gen, Row_Index'First, Row_Index'Last);
               Column : constant Column_Index :=
                  Map_Random.Between (Gen, Column_Index'First, Column_Index'Last);
            begin
               if Terrain (Row, Column) = Ground
                  and then not Is_Reserved (Row, Column)
               then
                  Terrain (Row, Column) := What;
                  Placed := Placed + 1;
               end if;
            end;
         end loop;
      end Place;
   begin
      Map_Random.Reset (Gen, Seed);
      Terrain := (others => (others => Ground));
      Place (Rock, Map_Random.Between (Gen, Game_Config.Min_Rocks, Game_Config.Max_Rocks));
      Place (Food, Map_Random.Between (Gen, Game_Config.Min_Bushes, Game_Config.Max_Bushes));

      Index_Bushes;
   end Generate;


   function Bush_At (Index : Bush_Index) return Position is (Bushes (Index));

   function Bush_Of (Position_At : Position) return Natural is
   begin
      for Index in Game_Config.Min_Bushes .. Bushes_Count loop
         if Bushes (Index) = Position_At then
            return Index;
         end if;
      end loop;
      return 0;
   end Bush_Of;

   function Row_Image (Row : Row_Index) return String is
      Text : String (Column_Index);
   begin
      for Column in Column_Index loop
         Text (Column) := Symbol (Terrain (Row, Column));
      end loop;
      return Text;
   end Row_Image;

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

   case Game_Config.Map_Mode is
      when Game_Config.Fixed_Layout => Load (Game_Config.Layout);
      when Game_Config.Generated    => Generate (Game_Config.Map_Seed);
   end case;

end Grid;