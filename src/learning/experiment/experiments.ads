with Survival;
with Training_Metrics;
package Experiments is

   type Experiment_Mode is (Random_Baseline, Training);

   type Evaluation_Result is record
      Outcome  :  Survival.Run_Status := Survival.Running;
      End_Day  :  Positive := 1;
      Reward   :  Integer  := 0;
   end record;

   type Results is record
      Wins : Natural := 0;
      Total_End_Day : Natural := 0;
      Total_Reward : Long_Long_Integer := 0;
      Evaluation  : Evaluation_Result;
   end record;

   function Run 
      (Episodes : Positive; Seed : Integer; Mode : Experiment_Mode;
         Metrics : in out Training_Metrics.Monitor;
         On_Progress : access procedure 
            (Completed : Positive; Snapshot : Results) := null) return Results;

end Experiments;