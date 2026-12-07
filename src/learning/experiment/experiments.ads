with Survival;
with Training_Metrics;
package Experiments is

   type Experiment_Mode is (Random_Baseline, Training);
   type Action_Tally is array (Survival.Action) of Natural;

   type Evaluation_Result is record
      Outcome  :  Survival.Run_Status := Survival.Running;
      End_Day  :  Positive := 1;
      Reward   :  Integer  := 0;
   end record;

   type Results is record
      Evaluation : Evaluation_Result;
   end record;

   type Episode_Report is record
      Episode : Positive;
      Epsilon : Float; -- 1.0 in random baseline
      Outcome : Survival.Run_Status;
      End_Day : Positive;
      Reward  : Integer;
      Steps   : Positive;
      Actions : Action_Tally; -- how many times each action was chosen
      Random_Steps : Natural; -- how many steps were randomlly taken
      New_States : Natural;   -- Q-table keys created 
      Avg_Abs_TD : Float;     -- mean |TD| over the non-final updates
      End_Abs_Td : Float;     -- |TD| of the final update
   end record;

   function Run 
      (Episodes : Positive; Seed : Integer; Mode : Experiment_Mode;
         Metrics : in out Training_Metrics.Monitor;
         On_Episode  : access procedure (Report : Episode_Report):= null;
         On_Progress : access procedure 
            (Completed : Positive; Metrics : Training_Metrics.Monitor) := null) return Results;

end Experiments;