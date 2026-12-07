with Ada.Strings.Fixed;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Float_Text_IO; 
with Ada.Strings;
with Survival; use Survival;

package body Metrics_Display is 

   function Int (Value : Long_Long_Integer; Width : Positive) return String is 
      (Ada.Strings.Fixed.Tail 
         (Ada.Strings.Fixed.Trim 
            (Long_Long_Integer'Image (Value),
               Ada.Strings.Both), Width));

   function Num (Value : Float; Width : Natural := 0) return String
   is
      Buffer : String (1 .. 16); 
   begin
      Ada.Float_Text_IO.Put (Buffer, Value, Aft => 1, Exp => 0);
      declare
         Text : constant String := Ada.Strings.Fixed.Trim (Buffer, Ada.Strings.Both);
      begin
         if width = 0 then
            return Text;
         end if;
      return Ada.Strings.Fixed.Tail (Text, Width);
      end;
   end Num;

   function Pct (Value : Float) return String
   is (Num (Value) & "%");

   procedure Display_Metrics (Metrics : Monitor) is
   begin
      Display_Episodes_Metrics (Metrics);
      Display_Steps_Metrics (Metrics);
   end Display_Metrics;

   procedure Display_Episodes_Metrics (Metrics : Monitor) is 
   begin
      Put_Line ("========== Episodes Metrics ============");

      Put_Line ("Episodes:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Episodes (Metrics)));
      Put_Line ("Wins:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Wins (Metrics))
                & " | Deaths:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Deaths (Metrics)));
      Put_Line ("Win rate: " & Pct (Training_Metrics.Win_Rate (Metrics)));
      Put_Line ("Average end day: "
                &  Num (Training_Metrics.Average_End_Day (Metrics)));
      Put_Line ("Average reward: "
                & Num (Training_Metrics.Average_Reward (Metrics)));
      Put_Line ("Best reward:"
                & Integer'Image (Training_Metrics.Best_Reward (Metrics)));

      Put_Line ("========================================");
   end Display_Episodes_Metrics;

   procedure Display_Steps_Metrics (Metrics : Monitor) is
   begin
      Put_Line ("========== STEPS METRICS ============");
      Put_Line ("Steps:" & Training_Metrics.Counter'Image
                  (Training_Metrics.Steps (Metrics))
                & " | Average per episode:"
                & Num (Training_Metrics.Average_Steps (Metrics)));
      Put_Line ("Random choices: "
                & Pct (Training_Metrics.Random_Choice_Rate (Metrics)));
      for A in Survival.Action loop
         Put_Line ("  " & Survival.Action'Image (A) & ": "
                   & Pct (Training_Metrics.Action_Share (Metrics, A)));
      end loop;
      Put_Line ("========================================");
   end Display_Steps_Metrics;

   procedure Display_Interval_Header is
   begin
      Put_Line ("Episodes      | Wins | Win rate | Avg day | Avg reward"
                              & " | Random |  Wait |  Move |   Eat");
   end Display_Interval_Header;

   procedure Display_Interval (Completed : Positive; Metrics : Monitor) 
   is
      Count : constant Long_Long_Integer := 
         Long_Long_Integer( Episodes (Metrics, Recent));
      First : constant Long_Long_Integer :=
         Long_Long_Integer (Completed) - Count + 1;
      Moves : constant Float := 
         Action_Share (Data => Metrics, Choice => Survival.Move_North, Over => Recent) +
         Action_Share (Data => Metrics, Choice => Survival.Move_South, Over => Recent) +
         Action_Share (Data => Metrics, Choice => Survival.Move_West, Over => Recent) +
         Action_Share (Data => Metrics, Choice => Survival.Move_East, Over => Recent);
   begin
      Put_Line
        (Int (First, 5) & " -" & Int (Long_Long_Integer (Completed), 5)
         & " | " & Int (Wins (Metrics, Recent), 4)
         & " | " & Num (Win_Rate (Metrics, Recent), 7) & "%"
         & " | " & Num (Average_End_Day (Metrics, Recent), 7)
         & " | " & Num (Average_Reward (Metrics, Recent), 10)
         & " | " & Num (Random_Choice_Rate (Metrics, Recent), 5) & "%"
         & " | " & Num (Action_Share (Metrics, Wait, Recent), 4) & "%"
         & " | " & Num (Moves, 4) & "%"
         & " | " & Num (Action_Share (Metrics, Eat, Recent), 3) & "%");
   end Display_Interval;
end Metrics_Display;