-- Covers Q-table initialization, lookup, and terminal temporal-difference updates.
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Experience;
with Grid;
with Q_Learning;
with Survival;

package body Q_Learning_Tests is

   use type Survival.Action;

   procedure Test_Terminal_Update
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Table : Q_Learning.Q_Table;
      Observation : constant Experience.Observation :=
        (Day => 1,
         Hunger => 0,
         Food => 29,
         Location => Grid.Start_Position,
         Fruits => (others => True),
         Tick => 0);
      Transition : constant Experience.Transition :=
        (Before => Observation,
         Choice => Survival.Eat,
         Reward => -100,
         After => Observation,
         Outcome => Survival.Dead);
      TD_Error : Float;
      Updated : Float;
   begin
      Assert (Q_Learning.Size (Table) = 0,
              "A new Q-table should contain no states");
      Assert (Q_Learning.Best_Action (Table, Observation) = Survival.Action'First,
              "An empty Q-table should select the first action");

      Q_Learning.Update (Table, Transition, TD_Error);
      Updated := Q_Learning.Get_Value (Table, Observation, Survival.Eat);
      Assert (Q_Learning.Size (Table) = 1,
              "A terminal update should add the before-state");
      Assert (abs (TD_Error - (-100.0)) < 1.0E-6,
              "Terminal TD error should equal the reward when prior value is zero");
      Assert (abs (Updated - (-10.0)) < 1.0E-6,
              "Terminal update should apply the 0.1 learning rate");
   end Test_Terminal_Update;

   overriding procedure Register_Tests (T : in out Test) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Terminal_Update'Access, "terminal update");
   end Register_Tests;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Q-Learning");
   end Name;

end Q_Learning_Tests;
