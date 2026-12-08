-- Covers initial state, end-of-day hunger, eating, pickup, and death.
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Grid;
with Survival;

package body Survival_Tests is

   use type Grid.Position;
   use type Grid.Tile;
   use type Survival.Run_Status;

   procedure Test_Initial_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
   begin
      Assert (Survival.Day (State) = 1, "A run should start on day 1");
      Assert (Survival.Tick (State) = 0, "A run should start at tick 0");
      Assert (Survival.Hunger (State) = 0, "A run should start without hunger");
      Assert (Survival.Food (State) = 29, "A run should start with 29 rations");
      Assert (Survival.Status (State) = Survival.Running,
              "A new run should be running");
      Assert (Survival.Player_Position (State) = Grid.Start_Position,
              "A run should start at the configured position");
   end Test_Initial_State;

   procedure Test_End_Day_And_Eating
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
   begin
      for Step in 1 .. 23 loop
         Survival.Step (State, Survival.Wait);
      end loop;
      Assert (Survival.Tick (State) = 23,
              "The run should reach tick 23 before an end-of-day transition");
      Survival.Step (State, Survival.Wait);
      Assert (Survival.Day (State) = 2, "Tick 24 should advance to day 2");
      Assert (Survival.Tick (State) = 0, "A new day should start at tick 0");
      Assert (Survival.Hunger (State) = 10,
              "A completed day should add 10 hunger");

      Survival.Step (State, Survival.Eat);
      Assert (Survival.Hunger (State) = 0,
              "Eating should relieve hunger by 30, down to zero");
      Assert (Survival.Food (State) = 28,
              "Eating should consume one ration");
   end Test_End_Day_And_Eating;

   procedure Test_Food_Pickup
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
   begin
      Survival.Step (State, Survival.Move_East);
      Survival.Step (State, Survival.Move_South);
      Assert (Survival.Player_Position (State) = (Row => 2, Column => 2),
              "Two valid moves should reach the map food tile");
      Assert (Survival.Food (State) = 33,
              "Collecting map food should add four rations up to capacity");
      Assert (not Survival.Has_Map_Food (State),
              "Map food should become unavailable after pickup");
      Assert (Survival.Tile_At (State, (Row => 2, Column => 2)) = Grid.Ground,
              "A collected map tile should appear as ground");
   end Test_Food_Pickup;

   procedure Test_Fatal_Hunger
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
   begin
      for Step in 1 .. 240 loop
         Survival.Step (State, Survival.Wait);
      end loop;
      Assert (Survival.Hunger (State) >= 100,
              "Ten completed days without eating should reach fatal hunger");
      Assert (Survival.Status (State) = Survival.Dead,
              "Fatal hunger should end the run");

      Survival.Step (State, Survival.Eat);
      Assert (Survival.Status (State) = Survival.Dead,
              "A dead run should ignore later actions");
   end Test_Fatal_Hunger;

   overriding procedure Register_Tests (T : in out Test) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Initial_State'Access, "initial state");
      Register_Routine (T, Test_End_Day_And_Eating'Access, "day and eating");
      Register_Routine (T, Test_Food_Pickup'Access, "food pickup");
      Register_Routine (T, Test_Fatal_Hunger'Access, "fatal hunger");
   end Register_Tests;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Survival");
   end Name;

end Survival_Tests;
