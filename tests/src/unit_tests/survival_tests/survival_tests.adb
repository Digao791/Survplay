-- Covers initial state, end-of-day hunger, eating, pickup, and death.
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Grid;
with Survival;
with Test_Map;

package body Survival_Tests is

   use type Grid.Position;
   use type Grid.Tile;
   use type Survival.Run_Status;
   use type Survival.Fruit_Flags;

   procedure Test_Initial_State
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
   begin
      Assert (Survival.Day (State) = 1, "A run should start on day 1");
      Assert (Survival.Tick (State) = 0, "A run should start at tick 0");
      Assert (Survival.Hunger (State) = 0, "A run should start without hunger");
      Assert (Survival.Food (State) = Survival.Initial_Food,
              "A run should start with Initial_Food rations");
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
      Last_Tick : constant Survival.Day_Tick := Survival.Day_Tick'Last;
   begin
      for Step in 1 .. Last_Tick loop
         Survival.Step (State, Survival.Wait);
      end loop;
      Assert (Survival.Tick (State) = Last_Tick,
              "The run should reach the last tick before an end-of-day transition");
      Survival.Step (State, Survival.Wait);
      Assert (Survival.Day (State) = 2, "The last tick should advance to day 2");
      Assert (Survival.Tick (State) = 0, "A new day should start at tick 0");
      Assert (Survival.Hunger (State) = Survival.Hunger_Per_Day,
              "A completed day should add Hunger_Per_Day");

      Survival.Step (State, Survival.Eat);
      Assert (Survival.Hunger (State)
                = Natural'Max (0, Survival.Hunger_Per_Day - Survival.Hunger_Relief),
              "Eating should relieve Hunger_Relief, never below zero");
      Assert (Survival.Food (State) = Survival.Initial_Food - 1,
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
      Assert (Survival.Player_Position (State) = Test_Map.Bush,
              "Two valid moves should reach the map food tile");
      Assert (Survival.Food (State) = Survival.Initial_Food + Survival.Rations_Per_Pickup,
              "Collecting map food should add Rations_Per_Pickup");
      Assert (Survival.Fruits (State) = Survival.Fruit_Flags'(False, True, True, others => False),
        "Only the picked bush (number 1) should lose its fruit");
      Assert (Survival.Tile_At (State, Test_Map.Bush) = Grid.Ground,
              "A collected map tile should appear as ground");
   end Test_Food_Pickup;

   procedure Test_Bush_Regrows
   (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
   begin
      Survival.Step (State, Survival.Move_East);
      Survival.Step (State, Survival.Move_South);   -- picks bush 1 at (2,2)
      Assert (not Survival.Fruits (State) (1), "Bush 1 should be picked");

      -- Wait Food_Regrow_Days days, eating once at the start of each day
      while Survival.Day (State) < 1 + Survival.Food_Regrow_Days
      and then Survival.Status (State) = Survival.Running
      loop
         Survival.Step
         (State, (if Survival.Tick (State) = 0 then Survival.Eat else Survival.Wait));
      end loop;
      Assert (Survival.Status (State) = Survival.Running,
            "The player should still be alive while the bush regrows");
      Assert (Survival.Fruits (State) (1),
            "Bush 1 should have fruit again after Food_Regrow_Days days");
      Assert (Survival.Tile_At (State, Test_Map.Bush) = Grid.Food,
            "A regrown bush should appear as food again");
   end Test_Bush_Regrows;
   procedure Test_Fatal_Hunger
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      State : Survival.Game_State;
      -- Whole days needed to go from 0 to Fatal_Hunger, rounded up
      Days_To_Die : constant Positive :=
        (Survival.Fatal_Hunger + Survival.Hunger_Per_Day - 1) / Survival.Hunger_Per_Day;
   begin
      for Step in 1 .. Days_To_Die * Survival.Ticks_Per_Day loop
         Survival.Step (State, Survival.Wait);
      end loop;
      Assert (Survival.Hunger (State) >= Survival.Fatal_Hunger,
              "Days without eating should reach fatal hunger");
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
      Register_Routine (T, Test_Bush_Regrows'Access, "bush regrows");
      Register_Routine (T, Test_Fatal_Hunger'Access, "fatal hunger");
   end Register_Tests;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Survival");
   end Name;

end Survival_Tests;
