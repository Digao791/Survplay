with Survival; use Survival;

package Training_Metrics is

   subtype Counter is Long_Long_Integer range 0 .. Long_Long_Integer'Last;

   type Monitor is limited private;

   procedure Record_Episode 
      (  Data  : in out Monitor;
         Outcome  : Run_Status;
         End_Day  : Positive;
         Reward : Integer)
   with Pre => Outcome in Dead | Goal_Reached;

   function Episodes(Data : Monitor) return Counter;
   function Wins  (Data : Monitor) return Counter;
   function Deaths (Data   : Monitor) return Counter;
   
   function Win_Rate (Data :  Monitor) return Float;
   function Average_End_Day   (Data : Monitor) return Float;
   function Average_Reward (Data : Monitor) return Float;

   function Best_Reward (Data : Monitor) return Integer;
   
   private

   type Counters is record
      Episodes :  Counter := 0;
      Wins     :  Counter :=  0;
      Deaths   :  Counter  := 0;
      Total_Days  :  Counter  := 0;
      Total_Reward : Long_Long_Integer := 0;
      Best_Reward : Integer := Integer'First;
   end record;

   type Monitor is limited record
      Total : Counters;
   end record;

end Training_Metrics;