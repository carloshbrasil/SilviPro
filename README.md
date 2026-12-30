# 🎯 Animação Procedural com EDO: Modelagem Matemática do Recuo de Câmera (Recoil)

![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?style=flat&logo=python&logoColor=white)
![NumPy](https://img.shields.io/badge/NumPy-013243?style=flat&logo=numpy&logoColor=white)
![SciPy](https://img.shields.io/badge/SciPy-8CAAE6?style=flat&logo=scipy&logoColor=white)
![Pandas](https://img.shields.io/badge/Pandas-150458?style=flat&logo=pandas&logoColor=white)
![Matplotlib](https://img.shields.io/badge/Matplotlib-11557C?style=flat)

Modelagem matemática e simulação computacional do deslocamento vertical de câmera (**Recoil**) em jogos de tiro em primeira pessoa (FPS) usando **Equações Diferenciais Ordinárias (EDOs) de segunda ordem**, com validação experimental por videometria (software **Tracker**) a partir de dados reais do jogo **VALORANT**.

<p align="center">
  <img src="assets/figura2_valorant.png" alt="Variáveis da EDO aplicadas ao motor gráfico do VALORANT" width="760">
</p>

---

## 📌 Sobre o Projeto

Em motores gráficos modernos, a **animação procedural** substitui parte das animações pré-gravadas (*keyframes*) por cálculos físicos em tempo real. Este trabalho demonstra como o clássico sistema **Massa-Mola-Amortecedor** atua como esqueleto matemático do recuo vertical de uma arma durante uma rajada contínua, permitindo controlar a resposta da câmera variando o coeficiente de amortecimento $c$.

---

## 🧮 Modelo Matemático

O deslocamento vertical normalizado da mira $x(t)$ é regido pela EDO linear de 2ª ordem não homogênea com coeficientes constantes:

$$m \frac{d^2x}{dt^2} + c \frac{dx}{dt} + kx = F(t)$$

<p align="center">
  <img src="assets/figura1_massamola.png" alt="Sistema Massa-Mola-Amortecedor" width="380">
</p>

### Parâmetros adotados

| Parâmetro | Valor | Significado no motor do jogo |
| :---: | :---: | :--- |
| $m$ | `1.0` | Massa inercial virtual da câmera |
| $k$ | `40.0` | Rigidez restauradora (tende a estabilizar a mira) |
| $c$ | `13.0` | Coeficiente de amortecimento (controle tático de recuo) |
| $F(t) = F_0$ | `40.0` | Força constante aplicada durante rajada contínua |
| $x(0),\; x'(0)$ | `0`, `0` | Condições iniciais (mira parte do repouso) |

Substituindo os valores, obtemos:

$$x'' + 13x' + 40x = 40$$

### Solução Analítica (Regime Superamortecido)

A equação característica $r^2 + 13r + 40 = 0$ possui discriminante $\Delta = 9 > 0$ e raízes reais distintas $r_1 = -5$ e $r_2 = -8$ ($\zeta \approx 1{,}028 > 1$), caracterizando um regime **superamortecido** (sem *overshoot*). Com solução particular $x_p = 1$ e condições iniciais $x(0) = 0$, $x'(0) = 0$:

$$x(t) = 1 - \frac{8}{3}e^{-5t} + \frac{5}{3}e^{-8t}$$

---

## 📊 Resultados

O script resolve numericamente a EDO via `scipy.integrate.odeint`, normaliza e suaviza os dados reais do Tracker (média móvel de 8 frames) e gera os gráficos comparativos e a animação em tempo real.

### Modelo Teórico vs. Dados Reais (Tracker / VALORANT)

| Modelo Teórico (EDO $c=13$) | Comparação: Dados Reais vs. Modelo EDO |
| :---: | :---: |
| ![Gráfico 1 — Modelo Teórico](grafico_1_modelos.png) | ![Gráfico 2 — Comparação Real vs EDO](grafico_2_comparacao.png) |

### Métricas Quantitativas

| Intervalo | RMSE | MAE | Correlação ($r$) | $R^2$ |
| :--- | :---: | :---: | :---: | :---: |
| **Fase de ascensão inicial (`0,0 s` – `1,2 s`)** | `0,0684` | `0,0518` | `0,9880` | `0,9525` |
| **Simulação completa (`0,0 s` – `3,0 s`)** | `0,1838` | `0,1358` | `0,8567` | `0,3649` |

- **Fase de ascensão (`0,0 s` – `1,2 s`):** a EDO superamortecida reproduz **95,25%** da variância do recuo vertical medido no jogo, atingindo 90% do alvo em `0,64 s` e 99% em `1,11 s`.
- **Fase de dispersão avançada (após `1,2 s`):** as divergências em relação à estabilização teórica em $x = 1{,}0$ decorrem da injeção intencional de ruído estocástico (**RNG**) e padrões de *spray* do jogo para balanceamento de *game design*.

---

## 🗂️ Estrutura do Repositório

```text
.
├── assets/
│   ├── figura1_massamola.png          # Diagrama do sistema Massa-Mola-Amortecedor
│   └── figura2_valorant.png           # Ilustração das variáveis da EDO no VALORANT
├── data/
│   └── dados_jogo.csv                 # Telemetria extraída via Tracker (separador ';', decimal ',')
├── docs/
│   └── Relatório Animação Procedural.pdf  # Relatório acadêmico completo
├── src/
│   └── simulacao_recoil.py            # Resolução da EDO, comparação com dados reais e animação
├── grafico_1_modelos.png              # Saída: curva teórica superamortecida (c = 13)
├── grafico_2_comparacao.png           # Saída: dados reais (Tracker) vs. modelo EDO
├── tabela_completa_relatorio.csv      # Saída: tabela sincronizada com 300 pontos
└── README.md
```

---

## 🚀 Como Executar

### 1. Pré-requisitos

Certifique-se de ter o **Python 3.10+** instalado e instale as dependências:

```bash
pip install numpy pandas matplotlib scipy
```

### 2. Rodar a simulação

Execute o script a partir da raiz do repositório (ou de dentro da pasta `src/`):

```bash
python src/simulacao_recoil.py
```

Ao executar, o programa:
1. Carrega e normaliza os dados de `data/dados_jogo.csv`;
2. Exporta a tabela sincronizada em `tabela_completa_relatorio.csv`;
3. Salva os gráficos de alta resolução `grafico_1_modelos.png` e `grafico_2_comparacao.png`;
4. Abre a **animação interativa** da mira comparando a EDO com os dados reais (*clique na janela para pausar/retomar*).

---

## 📄 Relatório Completo

O detalhamento teórico, a dedução analítica passo a passo e a metodologia de videometria estão disponíveis no relatório acadêmico:

- 📘 [Relatório Animação Procedural (PDF)](<docs/Relatório Animação Procedural.pdf>)

---

## 👨‍🎓 Autoria e Contexto Acadêmico

- **Autor:** Carlos Henrique Brasil Teixeira de Oliveira
- **Instituição:** Instituto Federal Fluminense (IFF) — Campus Bom Jesus do Itabapoana
- **Curso:** Bacharelado em Engenharia de Computação
- **Disciplina:** Equações Diferenciais — *Docente: Prof. Gustavo Stênio Magnago Neitzel* (2026)
