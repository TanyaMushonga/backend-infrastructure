# Contributing

We welcome contributions to this project! Here are some guidelines to help you get started.

## How to Contribute

1.  **Fork the repository** on GitHub.
2.  **Clone your fork** locally:
    ```bash
    git clone https://github.com/TanyaMushonga/backend-infrastructure.git
    cd backend-infrastructure
    ```
3.  **Create a new branch** for your feature or bugfix:
    ```bash
    git checkout -b feature/my-new-feature
    ```
4.  **Make your changes**. Be sure to test your Terraform configuration using `terraform validate` and `terraform plan`.
5.  **Commit your changes** with a descriptive commit message.
6.  **Push to your fork**:
    ```bash
    git push origin feature/my-new-feature
    ```
7.  **Submit a Pull Request** to the main repository.

## Requirements

- **Terraform**: Version 1.0 or higher.
- **Code Style**: Please follow standard Terraform best practices (naming conventions, formatting with `terraform fmt`).
- **Documentation**: Update the `README.md` if you make changes to the infrastructure architecture or variables.

## Reporting Issues

If you find a bug or have a suggestion, please open an issue in the repository. Provide as much detail as possible, including:

- A clear description of the issue.
- Steps to reproduce the problem.
- Relevant error logs or Terraform output.
