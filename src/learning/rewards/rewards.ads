with Experience;
with Survival;

package Rewards is

   function Outcome_Reward (Outcome : Survival.Run_Status) return Integer;

   function Day_Reward (Before, After : Experience.Observation;
      Outcome : Survival.Run_Status) return Integer;

   function Pickup_Reward (Before, After : Experience.Observation) return Integer;

   function Meal_Reward (Before, After : Experience.Observation) return Integer;

   function Total (Before, After : Experience.Observation; 
         Outcome : Survival.Run_Status) return Integer;


end Rewards;