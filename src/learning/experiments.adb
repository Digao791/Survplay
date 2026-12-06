with Ada.Numerics.Discrete_Random;
with Survival; use Survival;
with Experience;

package body Experiments is 

   use type Run_Status;

   package Random_Actions is new Ada.Numerics.Discrete_Random (Action);

   function Evaluate_Random 
      (Episodes : Positive; Seed : Integer) return Results 
   is
      Generator : Random_Actions.Generator;
      Summary   : Results;
   begin
      Random_Actions.Reset (Generator, Seed);
      for Episode in 1 .. Episodes loop
         declare
            Game : Game_State;
         begin
            while Status (Game) = Running loop
               declare
                  Turn : Experience.Transition;
               begin
                  Experience.Apply 
                     (Game, Random_Actions.Random (Generator), Turn);
                  Summary.Total_Reward := 
                     Summary.Total_Reward + Long_Long_Integer (Turn.Reward);
               end;
            end loop;

            Summary.Total_End_Day := Summary.Total_End_Day + Day (Game);
            if Status (Game) = Goal_Reached then
               Summary.Wins := Summary.Wins + 1;
            end if;
         end;
      end loop;
      return Summary;
   end Evaluate_Random;

end Experiments;