-- A small known map for the tests, built around Grid.Start_Position,
-- so the tests do not depend on Map_Mode, the seed or where the start is
with Grid;

package Test_Map is

   Start : constant Grid.Position := Grid.Start_Position;

   -- Two tiles east of the start
   Rock : constant Grid.Position :=
      (Row => Start.Row, Column => Start.Column + 2);

   -- One tile south-east of the start (East, then South). It is bush 1,
   -- the first food tile in reading order
   Bush : constant Grid.Position :=
      (Row => Start.Row + 1, Column => Start.Column + 1);

   -- Bushes in the map: Bush plus two in the bottom corners
   Bushes : constant := 3;

   -- Loads this map into Grid
   procedure Load;

end Test_Map;