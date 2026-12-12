(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 person4 person5 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 145)
         (= (citythreat city2) 957)
         (= (citythreat city3) 966)
         (= (citythreat city4) 275)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 2325)
         (route city0 city1)
         (= (timeTerre city1 city0) 2325)
         (route city1 city0)
         (= (timeTerre city5 city1) 2325)
         (route city5 city1)
         (= (timeTerre city1 city5) 2325)
         (route city1 city5)
         (= (timeTerre city1 city2) 869)
         (route city1 city2)
         (= (timeTerre city1 city3) 2823)
         (route city1 city3)
         (= (timeTerre city1 city4) 43)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 1585)
         (route city0 city2)
         (= (timeTerre city2 city0) 1585)
         (route city2 city0)
         (= (timeTerre city5 city2) 1585)
         (route city5 city2)
         (= (timeTerre city2 city5) 1585)
         (route city2 city5)
         (= (timeTerre city2 city1) 869)
         (route city2 city1)
         (= (timeTerre city2 city3) 1954)
         (route city2 city3)
         (= (timeTerre city2 city4) 826)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 1235)
         (route city0 city3)
         (= (timeTerre city3 city0) 1235)
         (route city3 city0)
         (= (timeTerre city5 city3) 1235)
         (route city5 city3)
         (= (timeTerre city3 city5) 1235)
         (route city3 city5)
         (= (timeTerre city3 city1) 2823)
         (route city3 city1)
         (= (timeTerre city3 city2) 1954)
         (route city3 city2)
         (= (timeTerre city3 city4) 2780)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 2286)
         (route city0 city4)
         (= (timeTerre city4 city0) 2286)
         (route city4 city0)
         (= (timeTerre city5 city4) 2286)
         (route city5 city4)
         (= (timeTerre city4 city5) 2286)
         (route city4 city5)
         (= (timeTerre city4 city1) 43)
         (route city4 city1)
         (= (timeTerre city4 city2) 826)
         (route city4 city2)
         (= (timeTerre city4 city3) 2780)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 2325 1585 1235 2286 
; Costs : 
; 145 957 966 275 
; Central flights : 
; 0 869 2823 43 
; 869 0 1954 826 
; 2823 1954 0 2780 
; 43 826 2780 0 