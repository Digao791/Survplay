with Ada.Numerics;
with Ada.Numerics.Discrete_Random;
with Survival; use Survival;
with Experience;
with Ada.Numerics.Float_Random;
with Q_Learning;

package body Experiments is 

   use type Run_Status;

   package Random_Actions is new Ada.Numerics.Discrete_Random (Action);

   Exploration_Rate : constant Float := 0.2;

   function Evaluate_Random 
      (Episodes : Positive; Seed : Integer; Mode : Experiment_Mode) return Results 
   is
      Generator : Random_Actions.Generator;
      Summary   : Results;
      Table     : Q_Learning.Q_Table;
      Exploration : Ada.Numerics.Float_Random.Generator;
   begin
      Random_Actions.Reset (Generator, Seed);
      Ada.Numerics.Float_Random.Reset (Exploration, Seed);

      for Episode in 1 .. Episodes loop
         declare
            Game : Game_State;
         begin
            while Status (Game) = Running loop
               declare
                  Turn : Experience.Transition;
                  Choice   : Action;
               begin
                  if Mode = Training and then 
                     Ada.Numerics.Float_Random.Random (Exploration) >= Exploration_Rate then
                     Choice := Q_Learning.Best_Action (Table, Experience.Observe (Game));
                  else
                     Choice := Random_Actions.Random (Generator);
                  end if;

                  Experience.Apply (Game, Choice, Turn);

                  if Mode = Training then
                     Q_Learning.Update (Table, Turn);
                  end if;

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