with Survival; use Survival;
with Game_Config;

package body Experience is

   function Observe (Game : Game_State) return Observation is
   (
      Day   =>    Day (Game),
      Hunger   => Hunger (Game), 
      Food => Food (Game) , 
      Location => Player_Position (Game),
      Food_Available => Has_Map_Food (Game), 
      Tick => Tick (Game)
   );

   procedure Apply 
      (Game : in out Game_State;
       Choice : Action;
       Result : out Transition)
   is
      Before : constant Observation := Observe (Game);
   begin
      Step (Game, Choice);
      declare
         Outcome : constant Run_Status := Status (Game);
         After   : constant Observation := Observe (Game);

         Base_Reward : constant Integer := 
            (case Outcome is
               when Dead => Game_Config.Reward_Death,
               when Goal_Reached    => Game_Config.Reward_Goal,
               when Running => 
                  (if After.Day > Before.Day then Game_Config.Reward_Day else 0));
         
         Pickup_Reward : constant Integer :=
            (if Before.Food_Available and then not After.Food_Available
             then Game_Config.Reward_Pickup else 0);

         Meal_Reward : constant Integer :=
         (if After.Food >= Before.Food then 0
            elsif Before.Hunger >= Hunger_Relief then Game_Config.Reward_Good_Meal
            else Game_Config.Reward_Wasted_Meal);
      begin
         Result := 
            (Before  => Before,
             Choice  => Choice,
             Reward  => Base_Reward + Pickup_Reward + Meal_Reward,
             After   => After,
             Outcome => Outcome);
      end;
   end Apply;
end Experience;