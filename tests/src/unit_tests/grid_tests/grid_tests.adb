-- Covers map tile lookup and movement into boundaries and rocks.
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Grid;
with Test_Map;

package body Grid_Tests is

   use type Grid.Position;
   use type Grid.Tile;

   procedure Test_Tiles
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
   begin
      Assert (Grid.Tile_At (Test_Map.Start) = Grid.Ground,
        "The start tile should be ground");
      Assert (Grid.Tile_At (Test_Map.Rock) = Grid.Rock,
        "The rock in the test map should be detected");
      Assert (Grid.Tile_At (Test_Map.Bush) = Grid.Food,
        "The food tile in the test map should be detected");

      Assert (Grid.Get_Bushes_Count = Test_Map.Bushes,
        "Every food tile should be counted as a bush");
      Assert (Grid.Bush_At (1) = Test_Map.Bush,
        "Bushes should be numbered in reading order");
   end Test_Tiles;

   procedure Test_Movement
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Start : constant Grid.Position := Grid.Start_Position;
      Corner : constant Grid.Position := (Row => 1, Column => 1);
      Beside_Rock : constant Grid.Position :=
      (Row => Test_Map.Rock.Row, Column => Test_Map.Rock.Column - 1);
   begin
      Assert (Grid.Move (Corner, Grid.North) = Corner, "North from the top boundary should not move");
      Assert (Grid.Move (Beside_Rock, Grid.East) = Beside_Rock, "Movement onto rock should not change position");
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
