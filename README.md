# Replication Package

**Climate Shocks, Attitudes Towards Intimate Partner Violence, and the Protective Role of Climate-Resilience Projects**

Amanda Guimbeau, Xinde James Ji, and Nidhiya Menon

*Journal of Economic Behavior & Organization (2026)*

---

## Overview

This package contains the Stata estimation code behind the regression tables in the published paper. It is released for transparency: readers can see how the published estimates were produced — samples, controls, fixed effects, weighting, and clustering.

The package contains **no data** and is **not designed to run stand alone**. The paper's datasets are built around the Bangladesh Demographic and Health Surveys (BDHS), including restricted cluster GPS coordinates and the 2007 domestic violence module, and the DHS Program's data use terms prohibit redistribution of these data in raw or derived form. The primary data sources are listed in [DATA_AVAILABILITY.md](DATA_AVAILABILITY.md).

## Contents

| File                           | Description                                                           |
| ------------------------------ | --------------------------------------------------------------------- |
| `01_main_regressions.do`       | Estimation code for the regression exhibits based on the BDHS samples |
| `02_agriculture_bcct_panel.do` | Estimation code for the agricultural outcomes panel                   |
| `DATA_AVAILABILITY.md`         | Primary data sources and access conditions                            |
| `LICENSE`                      | MIT license (code and documentation)                                  |

## Software

- Stata 16 or later
- User-written commands (available from SSC): `reghdfe`, `outreg2`, `todummy`

## Citation

If you use this code, please cite the paper:

> Guimbeau, A., Menon, N., & Ji, X. J. (2026). Climate shocks, attitudes towards intimate partner violence, and the protective role of climate-resilience projects. *Journal of Economic Behavior & Organization*, forthcoming.

## Contact

Data package is managed by James Ji, james.ji@uoguelph.ca. 

## License

MIT — see [LICENSE](LICENSE).
