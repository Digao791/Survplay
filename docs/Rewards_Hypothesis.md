### Hypotheses

This Documentation will be used to study behaviours choosed by the agent along project development.
Each Hypothesis must present what might be causing the agent to act as the way he is acting.
Ideally, each hypothesis must carrie a brief allegation and some kind of proof that backup.

Important, each hypothesis must have a commit or project version.

## Agent is being rewarded for waiting

Date: 08/12/2026     ·   Version  0.2.0       · Status: superseded

> [!IMPORTANT]
> This hypothesis describes an earlier reward configuration. In the current
> implementation, `Reward_Day` is `0` in
> [`src/settings/game_config.ads`](../src/settings/game_config.ads), so a
> completed day does not add +1 reward. Re-evaluate this hypothesis against
> the current rewards and training metrics before drawing conclusions.

Once the agent survives a day, it is rewarded with +1 point.
So, I believe that when the agent is waiting and this happens, it learns to Wait more than do something.
In this version, it has really nothing to do much as to eat.
In other words, we are rewarding the agent for doing nothing. 
it survives because it eats, not because it waits.

![Rewarding Wait Movement](./proofs/hyphotesis_1.png)