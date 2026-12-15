#include <iostream>
#include <cuda_runtime.h>
#include <cstdlib> // rand, srand
#include <ctime>   // time

// Kernel: funcao que e executada em paralelo dentro da GPU
__global__ void sumarVectores(const int* A, const int* B, int* C, int n) {
    // Como usamos 1 thread por bloco, o indice do elemento e blockIdx.x
    int i = blockIdx.x;

    if (i < n) {
        C[i] = A[i] + B[i];
    }
}

int main() {
    const int N = 50; // Quantidade de elementos dos vetores
    size_t bytes = N * sizeof(int);

    // 1. Reservar memoria no HOST (CPU)
    int* h_A = (int*)malloc(bytes);
    int* h_B = (int*)malloc(bytes);
    int* h_C = (int*)malloc(bytes);

    // Semilla para que os numeros mudem em cada execucao
    srand((unsigned)time(0));

    // Inicializar os vetores A e B com numeros aleatorios entre 1 e 50
    for (int i = 0; i < N; i++) {
        h_A[i] = rand() % 50 + 1; // Numeros aleatorios entre 1 e 50
        h_B[i] = rand() % 50 + 1;
    }

    // 2. Reservar memoria no DEVICE (GPU)
    int* d_A, * d_B, * d_C;
    cudaMalloc(&d_A, bytes);
    cudaMalloc(&d_B, bytes);
    cudaMalloc(&d_C, bytes);

    // 3. Copiar dados de entrada da CPU para a GPU
    cudaMemcpy(d_A, h_A, bytes, cudaMemcpyHostToDevice);
    cudaMemcpy(d_B, h_B, bytes, cudaMemcpyHostToDevice);

    // 4. Lancar o kernel na GPU:
    // <<<N blocos, 1 thread por bloco>>>
    sumarVectores << <N, 1 >> > (d_A, d_B, d_C, N);

    // Esperar a GPU terminar todos os blocos
    cudaDeviceSynchronize();

    // 5. Copiar o vetor resultado C da GPU de volta para a CPU
    cudaMemcpy(h_C, d_C, bytes, cudaMemcpyDeviceToHost);

    // Mostrar resultados no console
    std::cout << "Resultado de C[i] = A[i] + B[i] usando blockIdx.x:\n";
    for (int i = 0; i < N; i++) {
        std::cout << "Bloco " << i << " -> "
            << h_A[i] << " + " << h_B[i] << " = " << h_C[i] << "\n";
    }

    // 6. Liberar memoria tanto na GPU quanto na CPU
    cudaFree(d_A);
    cudaFree(d_B);
    cudaFree(d_C);
    free(h_A);
    free(h_B);
    free(h_C);

    system("pause");

    return 0;
}
