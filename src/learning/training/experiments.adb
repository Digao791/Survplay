with Ada.Numerics;
with Ada.Numerics.Discrete_Random;
with Ada.Text_IO;
with Survival; use Survival;
with Ada.Numerics.Float_Random;
with Q_Learning;
with Game_Config;

package body Experiments is 

   use type Run_Status;

   package Random_Actions is new Ada.Numerics.Discrete_Random (Action);

   Initial_Exploration_Rate : constant Float := Game_Config.Initial_Exploration_Rate;
   Final_Exploration_Rate : constant Float := Game_Config.Final_Exploration_Rate;
   Report_Interval : constant Positive := Game_Config.Report_Interval;

   function Evaluate_Greedy
      (Table   :  Q_Learning.Q_Table; Verbose : Boolean := False)
          return Evaluation_Result
   is
      Game  :  Game_State;
      Reward   :  Integer  := 0;
   begin
      while Status (Game) = Running loop
         declare  
            Choice   : constant Action := 
               Q_Learning.Best_Action(Table, Experience.Observe (Game));
            Turn     :  Experience.Transition;
         begin
            Experience.Apply  (Game, Choice, Turn);
            if Verbose and then Turn.Before.Hunger >= Fatal_Hunger - Hunger_Per_Day and then
                Turn.Before.Food > 0
               and then Turn.Before.Tick = Survival.Day_Tick'Last
            then
               Ada.Text_IO.Put_Line
               (Ada.Text_IO.Standard_Error,
                "Day" & Positive'Image (Turn.Before.Day)
                  & " | Tick" & Survival.Day_Tick'Image (Turn.Before.Tick)
                  & " | Chosen: " & Survival.Action'Image (Turn.Choice)
                  & " | Q(Eat):" & Float'Image
                  (Q_Learning.Get_Value (Table, Turn.Before, Survival.Eat))
                  & " | Q(Wait):" & Float'Image
                  (Q_Learning.Get_Value (Table, Turn.Before, Survival.Wait)));
            end if;
               
            Reward := Reward + Turn.Reward;
         end;
      end loop;

      return (Outcome => Status (Game), End_Day => Day (Game), Reward => Reward);
   end Evaluate_Greedy;

   function Exploration_Rate_At
   (Episode : Positive; Episodes : Positive) return Float
   is
   begin
      if Episodes = 1 or else Episode = 1 then
         return Initial_Exploration_Rate;
      elsif Episode = Episodes then
         return Final_Exploration_Rate;
      end if;

      return Initial_Exploration_Rate
      - (Initial_Exploration_Rate - Final_Exploration_Rate)
         * Float (Episode - 1) / Float (Episodes - 1);
   end Exploration_Rate_At;

   function Run 
      (Episodes : Positive; Seed : Integer; Mode : Experiment_Mode;
         Metrics : in out Training_Metrics.Monitor;
         On_Episode  : access procedure (Report : Episode_Report) := null;
         On_Progress : access procedure 
            (Completed : Positive; Metrics : Training_Metrics.Monitor) := null;
         On_Step     : access procedure (Report : Step_Report) := null) return Results 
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
            Epsilon : constant Float := Exploration_Rate_At (Episode, Episodes);
            Episode_Reward : Integer := 0;
            Episode_Steps  : Natural := 0;
            Size_Before    : constant Natural := Q_Learning.Size (Table);
            Tally          : Action_Tally := (others => 0);
            Random_Steps   : Natural := 0;
            Ordinary_TD    : Float := 0.0;   --  sum of |TD|, non-final updates
            Final_TD       : Float := 0.0;   --  |TD| of the final update
         begin
            while Status (Game) = Running loop
               declare
                  Turn : Experience.Transition;
                  Choice   : Action;
                  Exploring : Boolean;
               begin
                  if Mode = Training and then 
                     Ada.Numerics.Float_Random.Random (Exploration) >= Epsilon then
                     Exploring := False;
                     Choice := Q_Learning.Best_Action (Table, Experience.Observe (Game));
                  else
                     Exploring := True;
                     Choice := Random_Actions.Random (Generator);
                  end if;

                  Experience.Apply (Game, Choice, Turn);
                  Training_Metrics.Record_Step 
                     (Data => Metrics, Choice => Choice, Exploring => Exploring);

                  if Mode = Training then
                     declare
                        TD_Error : Float;
                     begin
                        Q_Learning.Update (Table, Turn, TD_Error);
                        Training_Metrics.Record_Learning 
                           (Metrics, TD_Error, Turn.Outcome /= Running);
                                                if Turn.Outcome = Running then
                        Ordinary_TD := Ordinary_TD + abs TD_Error;
                        else
                           Final_TD := abs TD_Error;
                        end if;
                     end;
                  end if;

                  Episode_Reward := Episode_Reward + Turn.Reward;
                  Episode_Steps  := Episode_Steps + 1;
                  Tally (Choice) := Tally (Choice) + 1;
                  if Exploring then
                     Random_Steps := Random_Steps + 1;
                  end if;

                  if On_Step /= null then
                     On_Step.all
                        ((Episode   => Episode,
                          Epsilon   => (if Mode = Training then Epsilon else 1.0),
                          Turn      => Turn,
                          Exploring => Exploring));
                  end if;
               end;
            end loop;

            Training_Metrics.Record_Episode
               (Metrics, Status (Game), Day (Game), Episode_Reward);

            if Mode = Training then
               Training_Metrics.Record_Table_Size (Metrics, Q_Learning.Size (Table));
            end if;

            if On_Episode /= null then
               On_Episode.all
                  ((Episode      => Episode,
                    Epsilon      => (if Mode = Training then Epsilon else 1.0),
                    Outcome      => Status (Game),
                    End_Day      => Day (Game),
                    Reward       => Episode_Reward,
                    Steps        => Episode_Steps,
                    Actions      => Tally,
                    Random_Steps => Random_Steps,
                    New_States   => Q_Learning.Size (Table) - Size_Before,
                    Avg_Abs_TD   =>
                       (if Episode_Steps > 1
                        then Ordinary_TD / Float (Episode_Steps - 1) else 0.0),
                    End_Abs_TD   => Final_TD));
            end if;

            if Episode mod Report_Interval = 0 then
               if Mode = Training then
                  declare
                     Check : constant Evaluation_Result :=
                        Evaluate_Greedy (Table);
                  begin
                     Training_Metrics.Record_Evaluation 
                        (Metrics, Episode, Check.Outcome, Check.End_Day, Check.Reward);
                  end;
               end if;

               if On_Progress /= null then
                  On_Progress.all (Episode, Metrics);
               end if;
               Training_Metrics.Reset_Interval (Metrics);
            end if;
         end;
      end loop;

      if Mode = Training then
         Summary.Evaluation := Evaluate_Greedy (Table, Verbose => True);
      end if;

      return Summary;
   end Run;

end Experiments;