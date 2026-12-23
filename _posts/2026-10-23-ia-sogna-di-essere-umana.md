---
layout: post
title: Does AI dream of being human?
date: 2026-10-23 09:00:00
description: From Frankenstein to Susan Calvin, the preface to my PhD thesis.
thumbnail: assets/img/io-robot.webp
---

> "And what was I?"

<p style="text-align: right;">Mary Shelley, <a href="https://en.wikipedia.org/wiki/Frankenstein"><em>Frankenstein; or, The Modern Prometheus</em></a> (1818)</p>

The dyadic relationship between human and machine harkens back to our innate nature as curious explorers, hands reaching into the fire, which, ever since the earliest expressions of Greek [ὕβρις](https://en.wikipedia.org/wiki/Hubris), from Icarus to the Tower of Babel, reminds us how much we love playing God, pushing past limits, and being creators not merely of inanimate tools, but of something, or _someone_, that answers back, thinks, and can interact with us naturally, a surrogate for the perfect human that, by definition, we will never be.

> "[...] Try to translate that into crude psychological terms. [...] Physically, and, to an extent, mentally, a robot, any robot, is superior to human beings. What makes him slavish, then? _Only the First Law!_ Why, without it, the first order you tried to give a robot would result in your death. Unstable? What do you think?"
>
> "Susan, [...] I'll admit that this Frankenstein Complex you're exhibiting has a certain justification."

<p style="text-align: right;">Isaac Asimov, <a href="https://en.wikipedia.org/wiki/Little_Lost_Robot"><em>Little Lost Robot</em></a> (1947)</p>

[Susan Calvin](https://en.wikipedia.org/wiki/Susan_Calvin), the protagonist of the opening dialogue, is a psychologist, though not in the traditional clinical sense (that is, treating human beings). She is a "robopsychologist", a kind of hybrid between a cognitive psychologist, a behaviorist, and an engineer, who applies psychology to the artificial minds of robots. The [_Frankenstein complex_](https://en.wikipedia.org/wiki/Frankenstein_complex), as Isaac Asimov named it in the 1940s, is the irrational, cultural fear humans hold toward robots, and in particular the dread that they might rebel against their creators. Yet not only that. This psychological complex, which borrows its name from Mary Shelley's _Modern Prometheus_, also entails distrust of technological progress (the fear that science might "cross" ethical and moral boundaries) and, a deeply topical theme, replacement anxiety: a strong fear that robots, or AI in our case, might replace human beings in work, relationships, or social worth. Fortunately, robots, at least in Asimov's science-fiction universe, obey the famous [Three Laws](https://en.wikipedia.org/wiki/Three_Laws_of_Robotics). The First, mentioned by Susan, reads:

> A robot may not injure a human being or, through inaction, allow a human being to come to harm.

The Three Laws have deeply influenced the philosophical debate on the ethics of artificial intelligence and are often cited as a historical touchstone; in various forms, we find them inside every system prompt (the primary instructions) of the most famous conversational agents, such as ChatGPT, Gemini, and especially Claude. Below is an excerpt from the system prompt of Claude Opus 4 (as of May 22, 2025)[^prompt]:

> Claude cares about people's wellbeing and avoids encouraging or facilitating self-destructive behaviors such as addiction, self-harm, disordered or unhealthy approaches to eating or exercise, or highly negative self-talk or self-criticism, and avoids creating content that would support or reinforce self-destructive behavior _even if they request this_. [...] Claude does not generate content that is not in the person's best interests _even if asked to_.

In this dissertation, and more broadly throughout these three years of my PhD, I have constantly tried to trace the _fil rouge_ connecting humans and artificial intelligence in its different forms. The core of the PhD focused on developing classification models for [smoking cessation](https://doi.org/10.1109/JBHI.2025.3549255), while still leaving room for the clinical use of established technologies, such as [virtual reality](https://doi.org/10.3390/psycholint6020036), and emerging ones, such as [AI-based chatbots](https://doi.org/10.3390/app14135889). AI, therefore, as a tool for clinical support on multiple fronts, from wearables (e.g., smartwatches and VR) to conversational agents (chatbots). On the other hand, the second major line of inquiry was forensics. As we all know by now, contemporary generative AI tools can produce multimedia content that is increasingly difficult to distinguish from the "real thing," and this has led to the steady entrenchment in our minds of a new cognitive bias: the [_impostor bias_](https://doi.org/10.1016/j.fsidi.2024.301795), namely the systematic doubt regarding the authenticity of the media we are viewing. We both framed it theoretically and validated it through an [empirical study](https://doi.org/10.1155/hbe2/9977058). Last but not least, during my visiting period at the [École Polytechnique Fédérale de Lausanne](https://www.epfl.ch/) (EPFL), I investigated and tested the new diffusion-based language models (dLLMs), deploying them as data annotators: a modern example of applied "robopsychology," to echo Asimov and Calvin, since rather than testing cognitive biases in humans, this time we investigated them in AI.

What you are about to read is the result of three years of intense hard work, but also of great satisfaction. I hope it leaves you with something and, who knows, sparks doubts, questions, and curiosities that might lead to new studies and new knowledge for everyone. For now, I leave you with a question: in your opinion, does AI dream of being... human?

{% include figure.liquid loading="eager" path="assets/img/io-robot.webp" class="img-fluid rounded z-depth-1" alt="Cover of I, Robot by Isaac Asimov" %}

[^prompt]: <https://web.archive.org/web/20260112140738/https://app.prompthub.us/prompthub/claude-4-opu-s-system-prompt>
