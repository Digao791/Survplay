-- Covers map tile lookup and movement into boundaries and rocks.
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Grid;

package body Grid_Tests is

   use type Grid.Position;
   use type Grid.Tile;

   procedure Test_Tiles
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Grid.Tile_At ((Row => 1, Column => 1)) = Grid.Ground,
              "The start tile should be ground");
      Assert (Grid.Tile_At ((Row => 1, Column => 3)) = Grid.Rock,
              "The first rock in the map layout should be detected");
      Assert (Grid.Tile_At ((Row => 2, Column => 2)) = Grid.Food,
              "The map food tile should be detected");
   end Test_Tiles;

   procedure Test_Movement
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Start : constant Grid.Position := Grid.Start_Position;
   begin
      Assert (Grid.Move (Start, Grid.North) = Start,
              "North from the top boundary should not move");
      Assert (Grid.Move ((Row => 1, Column => 2), Grid.East)
              = (Row => 1, Column => 2),
              "Movement onto rock should not change position");
   end Test_Movement;

   overriding procedure Register_Tests (T : in out Test) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Tiles'Access, "map tiles");
      Register_Routine (T, Test_Movement'Access, "blocked movement");
   end Register_Tests;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Grid");
   end Name;

end Grid_Tests;
