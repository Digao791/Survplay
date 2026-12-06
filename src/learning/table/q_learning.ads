with Experience;
with Survival; use Survival;

package Q_Learning is
   type Q_Table is private;

   function Best_Action 
      (Table   : Q_Table;
       State   : Experience.Observation) return Action;

   procedure Update
      (Table   : in out Q_Table;
       Turn    : Experience.Transition);

   private
   Hunger_Level_Count : constant Positive := 5;

   subtype Day_Index is Positive range 1 .. Survival_Goal;
   subtype Hunger_Index is Natural range 0 .. Hunger_Level_Count - 1;
   subtype Food_Index is Natural range 0 .. Initial_Food;

   type Values is 
      array (Day_Index, Hunger_Index, Food_Index, Action) of Float;

   type Q_Table is record
      Scores : Values := (others => (others => (others => (others => 0.0))));
   end record;

   
end Q_Learning;