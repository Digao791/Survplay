with Game_Config;
with Grid;

package body Rewards is
   use type Survival.Run_Status;

   function Outcome_Reward (Outcome : Survival.Run_Status) return Integer is
     (case Outcome is
        when Survival.Dead         => Game_Config.Reward_Death,
        when Survival.Goal_Reached => Game_Config.Reward_Goal,
        when Survival.Running      => 0);

   function Day_Reward
     (Before, After : Experience.Observation;
      Outcome       : Survival.Run_Status) return Integer is
     (if Outcome = Survival.Running and then After.Day > Before.Day
      then Game_Config.Reward_Day else 0);

   function Pickup_Reward (Before, After : Experience.Observation) return Integer is
     (if (for some Bush in Grid.Bush_Index =>
             Before.Fruits (Bush) and then not After.Fruits (Bush))
      then Game_Config.Reward_Pickup else 0);

   function Meal_Reward (Before, After : Experience.Observation) return Integer is
     (if After.Food >= Before.Food then 0
      elsif Before.Hunger >= Game_Config.Hunger_Relief
      then Game_Config.Reward_Good_Meal
      else Game_Config.Reward_Wasted_Meal);

   function Total
     (Before, After : Experience.Observation;
      Outcome       : Survival.Run_Status) return Integer is
     (Outcome_Reward (Outcome)
      + Day_Reward (Before, After, Outcome)
      + Pickup_Reward (Before, After)
      + Meal_Reward (Before, After));

end Rewards;