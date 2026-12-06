with Survival; use Survival;

package body Experience is

   function Observe (Game : Game_State) return Observation is
   (
      Day   =>    Day (Game),
      Hunger   => Hunger (Game), 
      Food => Food (Game) , 
      Location => Player_Position (Game),
      Food_Available => Has_Map_Food (Game)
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
      begin
         Result := 
            (Before  => Before,
             Choice  => Choice,
             Reward  => (case Outcome is
                           when Running => 1,
                           when Dead    => -100,
                           when Goal_Reached => 100),
             After   => Observe (Game),
             Outcome => Outcome);
      end;
   end Apply;
end Experience;