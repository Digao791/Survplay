-- Covers action transitions and meal and pickup reward calculations.
with AUnit.Assertions; use AUnit.Assertions;
with AUnit.Test_Cases;
with Experience;
with Survival;

package body Experience_Tests is

   use type Survival.Action;

   procedure Test_Wasted_Meal
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Game : Survival.Game_State;
      Result : Experience.Transition;
   begin
      Experience.Apply (Game, Survival.Eat, Result);
      Assert (Result.Reward = -1,
              "Eating before hunger reaches the relief threshold should be wasted");
      Assert (Result.Choice = Survival.Eat,
              "The transition should preserve the applied action");
   end Test_Wasted_Meal;

   procedure Test_Pickup_Reward
     (T : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (T);
      Game : Survival.Game_State;
      Result : Experience.Transition;
   begin
      Experience.Apply (Game, Survival.Move_East, Result);
      Experience.Apply (Game, Survival.Move_South, Result);
      Assert (Result.Reward = 5,
              "Moving onto map food should add the pickup reward");
      Assert (not Result.After.Food_Available,
              "The transition should record that map food was consumed");
   end Test_Pickup_Reward;

   overriding procedure Register_Tests (T : in out Test) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine (T, Test_Wasted_Meal'Access, "wasted meal reward");
      Register_Routine (T, Test_Pickup_Reward'Access, "pickup reward");
   end Register_Tests;

   overriding function Name (T : Test) return AUnit.Message_String is
      pragma Unreferenced (T);
   begin
      return AUnit.Format ("Experience");
   end Name;

end Experience_Tests;
