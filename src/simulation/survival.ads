with Grid;
with Game_Config;

package Survival is
   type Run_Status is (Running, Dead, Goal_Reached);
   type Game_State is private;
   type Action is (Wait, Eat, Move_North, Move_South, Move_West, Move_East);

   Hunger_Per_Day : constant Natural  := Game_Config.Hunger_Per_Day;
   Hunger_Relief  : constant Natural  := Game_Config.Hunger_Relief;
   Fatal_Hunger   : constant Natural  := Game_Config.Fatal_Hunger;
   Survival_Goal  : constant Positive := Game_Config.Survival_Days;
   Initial_Food   : constant Positive := Game_Config.Initial_Food;
   Food_Capacity  : constant Positive := Game_Config.Food_Capacity;
   Rations_Per_Pickup : constant Positive := Game_Config.Rations_Per_Pickup;
   Ticks_Per_Day  : constant Positive := Game_Config.Ticks_Per_Day;

   Food_Regrow_Days : constant Positive := Game_Config.Food_Regrow_Days;

   -- One flag per bush (Grid.Bush_Index): True while it has fruit
   type Fruit_Flags is array (Grid.Bush_Index) of Boolean;

   subtype Day_Tick is Natural range 0 .. Ticks_Per_Day - 1;

   procedure Step(State : in out Game_State; Choice : Action);
   function Day (State : Game_State) return Positive;
   function Hunger (State : Game_State) return Natural;
   function Status (State : Game_State) return Run_Status;
   function Food (State : Game_State) return Natural;
   function Player_Position (State : Game_State) return Grid.Position;
   function Tile_At(State : Game_State; Position : Grid.Position) return Grid.Tile;
   function Tick (State: Game_State) return Day_Tick;
   function Fruits (State : Game_State) return Fruit_Flags;

   private

      -- Days until each bush has fruit again (0 = it has fruit now)
      type Regrow_Days is array (Grid.Bush_Index) of Natural;

      type Game_State is record
         Current_Day    : Positive := 1;
         Hunger_Level   : Natural := 0;
         Current_Status : Run_Status := Running;
         Food_Stock     : Natural := Initial_Food;
         Location       : Grid.Position := Grid.Start_Position;
         Regrow_In      : Regrow_Days := (others => 0);
         Current_Tick   : Day_Tick := Day_Tick'First;
      end record;
end Survival;